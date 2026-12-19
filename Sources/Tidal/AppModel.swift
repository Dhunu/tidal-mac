import AppKit
import Foundation
import SwiftUI
import TidalCore

/// Settings keys, shared by the Settings window and the app.
enum Preference {
    static let showDockBadge = "showDockBadge"
    static let showMenuBar = "showMenuBar"

    static func flag(_ key: String) -> Bool {
        UserDefaults.standard.object(forKey: key) as? Bool ?? true
    }
}

enum ViewMode: String, CaseIterable, Identifiable {
    case board, list
    var id: String { rawValue }
    var label: String { self == .board ? "Board" : "List" }
}

/// One row in the sidebar that can be selected. A period keeps its workspace, because two workspaces can share period names.
enum SidebarItem: Hashable {
    case all
    case project(String)
    case period(workspaceId: String, Period)
}

/// Holds what the window shows. All reads and writes go through TaskStore.
@MainActor
@Observable
final class AppModel {
    private(set) var tasks: [Task] = []
    private(set) var projects: [Project] = []
    private(set) var workspaces: [Workspace] = []
    private(set) var tags: [StoredTag] = []
    private(set) var tagIdsByTask: [String: [String]] = [:]
    var selection: SidebarItem = .all
    var query = ""
    var view: ViewMode = .board
    /// Why the last action failed. Shown to the person, then cleared.
    private(set) var error: String?
    /// The ticket open in the editor, if any.
    var editing: Task?
    /// True when `editing` is a new ticket that is not saved yet. Cancel then leaves nothing behind.
    private(set) var editingIsNew = false
    private let store: TaskStore

    init(store: TaskStore) {
        self.store = store
        reload()
        // Another process (the import command) may have changed the database; pick it up when the app comes forward.
        NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            _Concurrency.Task { @MainActor in self?.reload() }
        }
    }

    /// The app's database. Created on first launch; the import CLI fills it.
    static func defaultStore() throws -> TaskStore {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Tidal", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return TaskStore(db: try Database.open(at: dir.appendingPathComponent("tidal.sqlite").path))
    }

    func reload() {
        do {
            tasks = try store.live()
            projects = try store.projects()
            workspaces = try store.workspaces()
            tags = try store.tags()
            tagIdsByTask = try store.tagIdsByTask()
            refreshBadge()
        } catch {
            report("Could not read tickets", error)
        }
    }

    func clearError() { error = nil }

    private func report(_ what: String, _ err: Error) {
        error = "\(what): \(err.localizedDescription)"
    }

    var selectedProjectId: String? {
        if case .project(let id) = selection { return id }
        return nil
    }

    var filter: TaskFilter {
        switch selection {
        case .all:
            TaskFilter(query: query)
        case .project(let id):
            TaskFilter(projectId: id, query: query)
        case .period(let workspaceId, let p):
            TaskFilter(period: p,
                       periodProjectIds: Set(projects.filter { $0.workspaceId == workspaceId }.map(\.id)),
                       query: query)
        }
    }

    var title: String {
        switch selection {
        case .all: "All tickets"
        case .project(let id): projectName(id) ?? "Project"
        case .period(_, let p): p.name
        }
    }

    /// The sidebar's period rows for one workspace, as the tracker lists them.
    func periods(in workspace: Workspace) -> [Period] {
        let today = Periods.today()
        let custom = (try? store.customPeriods(workspaceId: workspace.id)) ?? []
        return Periods.visible(Periods.sidebar(workspace.periodRule, custom: custom, today: today), today: today)
    }

    /// Tickets in one column, after the filter, newest first.
    func tasks(in status: Status) -> [Task] {
        tasks.filter { $0.status == status && filter.matches($0) }
    }

    /// Every ticket that passes the filter, for the list view.
    var filtered: [Task] { tasks.filter(filter.matches) }

    /// Projects of one workspace, by name.
    func projects(in workspace: Workspace) -> [Project] {
        projects.filter { $0.workspaceId == workspace.id }
    }

    func projectName(_ id: String?) -> String? {
        projects.first { $0.id == id }?.name
    }

    /// Tickets that are not Done. Shown in the menu bar and, if turned on, on the Dock icon.
    var openCount: Int { tasks.filter { $0.status != .done }.count }

    /// Sets the Dock badge to the open count, or clears it when the setting is off or nothing is open.
    func refreshBadge() {
        let label = Preference.flag(Preference.showDockBadge) && openCount > 0 ? "\(openCount)" : nil
        NSApplication.shared.dockTile.badgeLabel = label
    }

    /// Names of the tags on a ticket, in name order.
    func tagNames(for task: Task) -> [String] {
        let ids = Set(tagIdsByTask[task.id] ?? [])
        return tags.filter { ids.contains($0.id) }.map(\.name)
    }

    /// Opens an existing ticket in the editor.
    func open(_ task: Task) {
        editingIsNew = false
        editing = task
    }

    /// Opens a new ticket in the editor. Nothing is saved until the person presses Save.
    func beginNewTask(status: Status = .todo) {
        editingIsNew = true
        editing = Task.blank(projectId: selectedProjectId, status: status, now: Stamp.now())
    }

    /// Saves the editor's draft. A new ticket is inserted here, so Cancel never leaves a placeholder.
    /// Throws TaskDraft.Problem for invalid input; the stored ticket is then unchanged.
    func save(_ task: Task, with draft: TaskDraft) throws {
        let next = try draft.apply(to: task, now: Stamp.now())
        do {
            try store.saveTask(next, tagIds: draft.tagIds, basedOn: editingIsNew ? nil : task.updatedAt)
        } catch {
            report("Could not save ticket", error)
            throw error
        }
        editing = nil
        reload()
    }

    /// Soft-deletes a ticket. Returns false when it failed, so the editor can stay open with the message.
    @discardableResult
    func delete(_ task: Task) -> Bool {
        do {
            try store.delete(id: task.id, at: Stamp.now())
            editing = nil
            reload()
            return true
        } catch {
            report("Could not delete ticket", error)
            return false
        }
    }

    func move(taskId: String, to status: Status) {
        guard var task = tasks.first(where: { $0.id == taskId }), task.status != status else { return }
        let now = Stamp.now()
        task.status = status
        task.updatedAt = now
        task.completedAt = status == .done ? now : nil
        do {
            try store.save(task)
            reload()
        } catch {
            report("Could not move ticket", error)
        }
    }
}
