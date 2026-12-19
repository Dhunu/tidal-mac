import Foundation
import GRDB

/// The shape of the web tracker's export (getState). Extra fields are ignored.
public struct ExportFile: Decodable, Sendable {
    public var workspaces: [ExportWorkspace]
    public var projects: [Project]
    public var tasks: [Task]
    /// Custom periods of every workspace. Older exports may lack them.
    public var periods: [StoredPeriod]?
    public var tags: [StoredTag]?
}

/// Only the tag links of each ticket, read from the same export. A missing tagIds means "not in this export".
struct TagLinks: Decodable {
    var tasks: [Link]
    struct Link: Decodable {
        var id: String
        var tagIds: [String]?
    }
}

/// The tracker writes the period rule nested; the app stores it flat.
public struct ExportWorkspace: Decodable, Sendable {
    public var id: String
    public var name: String
    public var archivedAt: String?
    public var periodRule: Rule

    public struct Rule: Decodable, Sendable {
        public var kind: PeriodKind
        public var sprintDays: Int
        public var sprintStart: String?
    }

    public var workspace: Workspace {
        Workspace(id: id, name: name, archivedAt: archivedAt, periodKind: periodRule.kind,
                  sprintDays: periodRule.sprintDays, sprintStart: periodRule.sprintStart)
    }
}

public struct ImportCounts: Equatable, Sendable {
    public var workspaces: Int
    public var projects: Int
    public var tasks: Int
}

public enum Importer {
    /// Copies the export into the database. Safe to re-run, and it never undoes work done in the app:
    /// a row deleted locally stays deleted, and a row edited locally after the export was made is kept.
    public static func run(_ json: Data, into db: DatabaseQueue) throws -> ImportCounts {
        let file = try JSONDecoder().decode(ExportFile.self, from: json)
        let links = try JSONDecoder().decode(TagLinks.self, from: json).tasks
        try db.write { db in
            for w in file.workspaces { try w.workspace.save(db) }
            for p in file.projects where try projectIsWritable(p, in: db) {
                try p.save(db)
            }
            for period in file.periods ?? [] { try period.save(db) }
            for tag in file.tags ?? [] { try tag.save(db) }
            let tagIdsById = Dictionary(links.map { ($0.id, $0.tagIds) }, uniquingKeysWith: { first, _ in first })
            for t in file.tasks where try taskIsWritable(t, in: db) {
                try t.save(db)
                if let tagIds = tagIdsById[t.id] ?? nil {
                    try db.execute(sql: "DELETE FROM taskTag WHERE taskId = ?", arguments: [t.id])
                    for tagId in Set(tagIds) {
                        try db.execute(sql: "INSERT OR IGNORE INTO taskTag (taskId, tagId) VALUES (?, ?)", arguments: [t.id, tagId])
                    }
                }
            }
        }
        return ImportCounts(workspaces: file.workspaces.count, projects: file.projects.count, tasks: file.tasks.count)
    }

    /// A ticket can be written unless it was deleted here, or edited here after the export was made.
    static func taskIsWritable(_ incoming: Task, in db: GRDB.Database) throws -> Bool {
        guard let local = try Task.fetchOne(db, key: incoming.id) else { return true }
        if local.deletedAt != nil { return false }
        if let mine = Stamp.date(local.updatedAt), let theirs = Stamp.date(incoming.updatedAt), mine > theirs {
            return false
        }
        return true
    }

    /// A project can be written unless it was deleted in the app.
    static func projectIsWritable(_ incoming: Project, in db: GRDB.Database) throws -> Bool {
        guard let local = try Project.fetchOne(db, key: incoming.id) else { return true }
        return local.deletedAt == nil
    }
}
