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

/// A custom period typed in by an admin in the tracker. Automatic periods are computed, not stored.
public struct StoredPeriod: Codable, FetchableRecord, PersistableRecord, Sendable {
    public static let databaseTableName = "period"
    public var id: String
    public var workspaceId: String
    public var name: String
    public var startDate: String
    public var endDate: String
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

    public func customPeriods(workspaceId: String) throws -> [StoredPeriod] {
        try db.read { db in
            try StoredPeriod.filter(Column("workspaceId") == workspaceId).order(Column("startDate")).fetchAll(db)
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
