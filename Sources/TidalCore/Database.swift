import Foundation
import GRDB

/// The local SQLite file. Schema changes are numbered migrations; never edit an applied one.
public enum Database {
    public static func open(at path: String) throws -> DatabaseQueue {
        let queue = try DatabaseQueue(path: path)
        try migrator.migrate(queue)
        return queue
    }

    /// An in-memory database for tests.
    public static func inMemory() throws -> DatabaseQueue {
        let queue = try DatabaseQueue()
        try migrator.migrate(queue)
        return queue
    }

    static var migrator: DatabaseMigrator {
        var migrator = DatabaseMigrator()
        migrator.registerMigration("v1-core") { db in
            try db.create(table: "workspace") { t in
                t.primaryKey("id", .text)
                t.column("name", .text).notNull()
                t.column("archivedAt", .text)
            }
            try db.create(table: "project") { t in
                t.primaryKey("id", .text)
                t.column("workspaceId", .text).notNull().references("workspace")
                t.column("name", .text).notNull()
                t.column("color", .text).notNull()
                t.column("deletedAt", .text)
            }
            try db.create(table: "task") { t in
                t.primaryKey("id", .text)
                t.column("projectId", .text).references("project")
                t.column("title", .text).notNull()
                t.column("notes", .text).notNull().defaults(to: "")
                t.column("status", .text).notNull()
                    .check(sql: "status IN ('todo','doing','review','devdone','qa','hold','done')")
                t.column("priority", .text).notNull()
                    .check(sql: "priority IN ('low','medium','high','urgent')")
                t.column("dueDate", .text)
                t.column("assigneeId", .text)
                t.column("startDate", .text).notNull()
                t.column("endDate", .text).notNull()
                t.column("createdAt", .text).notNull()
                t.column("updatedAt", .text).notNull()
                t.column("completedAt", .text)
                t.column("deletedAt", .text)
            }
            try db.create(index: "task_status", on: "task", columns: ["status"])
            try db.create(index: "task_updated", on: "task", columns: ["updatedAt"])
        }
        migrator.registerMigration("v2-periods") { db in
            try db.execute(sql: """
                ALTER TABLE workspace ADD COLUMN periodKind TEXT NOT NULL DEFAULT 'month'
                    CHECK (periodKind IN ('month','quarter','sprint'))
                """)
            try db.execute(sql: "ALTER TABLE workspace ADD COLUMN sprintDays INTEGER NOT NULL DEFAULT 14")
            try db.execute(sql: "ALTER TABLE workspace ADD COLUMN sprintStart TEXT")
            try db.create(table: "period") { t in
                t.primaryKey("id", .text)
                t.column("workspaceId", .text).notNull().references("workspace")
                t.column("name", .text).notNull()
                t.column("startDate", .text).notNull()
                t.column("endDate", .text).notNull()
            }
        }
        migrator.registerMigration("v3-tags") { db in
            try db.create(table: "tag") { t in
                t.primaryKey("id", .text)
                t.column("workspaceId", .text).notNull().references("workspace")
                t.column("name", .text).notNull()
            }
            try db.create(table: "taskTag") { t in
                t.column("taskId", .text).notNull().references("task", onDelete: .cascade)
                t.column("tagId", .text).notNull().references("tag", onDelete: .cascade)
                t.primaryKey(["taskId", "tagId"])
            }
        }
        return migrator
    }
}
