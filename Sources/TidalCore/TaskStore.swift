import Foundation
import GRDB

extension Task: FetchableRecord, PersistableRecord {
    public static let databaseTableName = "task"
}

extension Project: FetchableRecord, PersistableRecord {
    public static let databaseTableName = "project"
}

extension Workspace: FetchableRecord, PersistableRecord {
    public static let databaseTableName = "workspace"
}

/// Reads and writes tickets. Deletes are soft (deletedAt), as in the web tracker.
public struct TaskStore: Sendable {
    public let db: DatabaseQueue

    public init(db: DatabaseQueue) { self.db = db }

    public func live() throws -> [Task] {
        try db.read { db in
            try Task.filter(Column("deletedAt") == nil).order(Column("updatedAt").desc).fetchAll(db)
        }
    }

    /// Workspaces that are not archived, by name.
    public func workspaces() throws -> [Workspace] {
        try db.read { db in
            try Workspace.filter(Column("archivedAt") == nil).order(Column("name")).fetchAll(db)
        }
    }

    public func projects() throws -> [Project] {
        try db.read { db in
            try Project.filter(Column("deletedAt") == nil).order(Column("name")).fetchAll(db)
        }
    }

    public func save(_ task: Task) throws {
        try db.write { db in try task.save(db) }
    }

    /// Marks a ticket deleted. The row stays so a later sync can see the deletion.
    public func delete(id: String, at now: String) throws {
        try db.write { db in
            try db.execute(
                sql: "UPDATE task SET deletedAt = ?, updatedAt = ? WHERE id = ?",
                arguments: [now, now, id]
            )
        }
    }
}
