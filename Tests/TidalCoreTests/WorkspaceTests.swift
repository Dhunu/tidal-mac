import Foundation
import GRDB
import Testing
@testable import TidalCore

@Test func listsOnlyActiveWorkspacesByName() throws {
    let db = try Database.inMemory()
    try db.write { db in
        try db.execute(sql: "INSERT INTO workspace (id, name, archivedAt) VALUES ('b', 'Beta', NULL), ('a', 'Alpha', NULL), ('x', 'Old', '2026-01-01')")
    }
    #expect(try TaskStore(db: db).workspaces().map(\.name) == ["Alpha", "Beta"])
}
