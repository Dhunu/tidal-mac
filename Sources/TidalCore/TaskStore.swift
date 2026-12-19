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

public enum TaskStoreError: LocalizedError, Equatable {
    case changedElsewhere

    public var errorDescription: String? {
        "This ticket changed while you were editing it. Close it and open it again to see the latest version."
    }
}

/// A tag in one workspace. Tickets link to tags through taskTag.
public struct StoredTag: Codable, Identifiable, Hashable, FetchableRecord, PersistableRecord, Sendable {
    public static let databaseTableName = "tag"
    public var id: String
    public var workspaceId: String
    public var name: String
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

    public func tags() throws -> [StoredTag] {
        try db.read { try StoredTag.order(Column("name")).fetchAll($0) }
    }

    /// Tag ids on each ticket, keyed by task id. Tickets without tags are absent.
    public func tagIdsByTask() throws -> [String: [String]] {
        try db.read { db in
            var out: [String: [String]] = [:]
            for row in try Row.fetchAll(db, sql: "SELECT taskId, tagId FROM taskTag ORDER BY tagId") {
                out[row["taskId"], default: []].append(row["tagId"])
            }
            return out
        }
    }

    /// Saves a ticket and its tags in one transaction, so a failed tag write leaves the ticket unchanged.
    /// `basedOn` is the updatedAt the editor opened with (nil for a new ticket). If the stored ticket has
    /// changed since, nothing is written and the caller gets `TaskStoreError.changedElsewhere`.
    public func saveTask(_ task: Task, tagIds: [String], basedOn: String?) throws {
        try db.write { db in
            if try Task.fetchOne(db, key: task.id)?.updatedAt != basedOn {
                throw TaskStoreError.changedElsewhere
            }
            try task.save(db)
            try db.execute(sql: "DELETE FROM taskTag WHERE taskId = ?", arguments: [task.id])
            for id in Set(tagIds) {
                try db.execute(sql: "INSERT INTO taskTag (taskId, tagId) VALUES (?, ?)", arguments: [task.id, id])
            }
        }
    }

    /// Replaces the tags on one ticket.
    public func setTagIds(_ ids: [String], for taskId: String) throws {
        try db.write { db in
            try db.execute(sql: "DELETE FROM taskTag WHERE taskId = ?", arguments: [taskId])
            for id in Set(ids) {
                try db.execute(sql: "INSERT INTO taskTag (taskId, tagId) VALUES (?, ?)", arguments: [taskId, id])
            }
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

    /// Reads one ticket, including deleted ones, by id.
    public func task(id: String) throws -> Task? {
        try db.read { try Task.fetchOne($0, key: id) }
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
