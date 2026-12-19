import Foundation
import GRDB

/// The shape of the web tracker's export (getState). Extra fields are ignored.
public struct ExportFile: Decodable, Sendable {
    public var workspaces: [Workspace]
    public var projects: [Project]
    public var tasks: [Task]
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
            for w in file.workspaces { try w.save(db) }
            for p in file.projects { try p.save(db) }
            for t in file.tasks { try t.save(db) }
        }
        return ImportCounts(workspaces: file.workspaces.count, projects: file.projects.count, tasks: file.tasks.count)
    }
}
