import Foundation
import SwiftUI
import TidalCore

/// Holds what the window shows. All reads and writes go through TaskStore.
enum ViewMode: String, CaseIterable, Identifiable {
    case board, list
    var id: String { rawValue }
    var label: String { self == .board ? "Board" : "List" }
}

@MainActor
@Observable
final class AppModel {
    private(set) var tasks: [Task] = []
    private(set) var projects: [Project] = []
    private(set) var workspaces: [Workspace] = []
    /// nil means every project.
    var selectedProjectId: String?
    var query = ""
    var view: ViewMode = .board
    private(set) var error: String?
    /// The ticket open in the editor, if any.
    var editing: Task?
    private let store: TaskStore

    init(store: TaskStore) {
        self.store = store
        reload()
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
            error = nil
        } catch {
            self.error = "Could not read tickets: \(error.localizedDescription)"
        }
    }

    var filter: TaskFilter { TaskFilter(projectId: selectedProjectId, query: query) }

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

    /// Saves the draft onto the task. Throws TaskDraft.Problem for invalid input, and the task is left as it was.
    func update(_ task: Task, with draft: TaskDraft) throws {
        let now = ISO8601DateFormatter().string(from: .now)
        let next = try draft.apply(to: task, now: now)
        try store.save(next)
        reload()
    }

    /// Adds a ticket and returns it, so the editor can open straight away.
    func addTask(status: Status = .todo) -> Task? {
        let now = ISO8601DateFormatter().string(from: .now)
        let task = Task.blank(projectId: selectedProjectId, status: status, now: now)
        do {
            try store.save(task)
            reload()
            return task
        } catch {
            self.error = "Could not add ticket: \(error.localizedDescription)"
            return nil
        }
    }

    func delete(_ task: Task) {
        do {
            try store.delete(id: task.id, at: ISO8601DateFormatter().string(from: .now))
            reload()
        } catch {
            self.error = "Could not delete ticket: \(error.localizedDescription)"
        }
    }

    func move(taskId: String, to status: Status) {
        guard var task = tasks.first(where: { $0.id == taskId }), task.status != status else { return }
        let now = ISO8601DateFormatter().string(from: .now)
        task.status = status
        task.updatedAt = now
        task.completedAt = status == .done ? now : nil
        do {
            try store.save(task)
            reload()
        } catch {
            self.error = "Could not move ticket: \(error.localizedDescription)"
        }
    }
}
