import Foundation
import SwiftUI
import TidalCore

/// Holds what the window shows. All reads and writes go through TaskStore.
@MainActor
@Observable
final class AppModel {
    private(set) var tasks: [Task] = []
    private(set) var projects: [Project] = []
    /// nil means every project.
    var selectedProjectId: String?
    private(set) var error: String?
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
            error = nil
        } catch {
            self.error = "Could not read tickets: \(error.localizedDescription)"
        }
    }

    /// Tickets in one column, for the selected project, newest first.
    func tasks(in status: Status) -> [Task] {
        tasks.filter { $0.status == status && (selectedProjectId == nil || $0.projectId == selectedProjectId) }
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
