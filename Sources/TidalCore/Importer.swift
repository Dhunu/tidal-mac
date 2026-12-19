import Foundation
import GRDB

/// The shape of the web tracker's export (getState). Extra fields are ignored.
public struct ExportFile: Decodable, Sendable {
    public var workspaces: [ExportWorkspace]
    public var projects: [Project]
    public var tasks: [Task]
    /// Custom periods of every workspace. Older exports may lack them.
    public var periods: [StoredPeriod]?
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
    /// Copies the export into the database. Rows with the same id are overwritten, so a re-run is safe.
    public static func run(_ json: Data, into db: DatabaseQueue) throws -> ImportCounts {
        let file = try JSONDecoder().decode(ExportFile.self, from: json)
        try db.write { db in
            for w in file.workspaces { try w.workspace.save(db) }
            for p in file.projects { try p.save(db) }
            for t in file.tasks { try t.save(db) }
            for period in file.periods ?? [] { try period.save(db) }
        }
        return ImportCounts(workspaces: file.workspaces.count, projects: file.projects.count, tasks: file.tasks.count)
    }
}
