import Foundation
import GRDB
import Testing
@testable import TidalCore

@Test func tagsRoundTripAndReplace() throws {
    let db = try Database.inMemory()
    let store = TaskStore(db: db)
    try db.write { db in
        try db.execute(sql: "INSERT INTO workspace (id, name) VALUES ('w', 'W')")
        try db.execute(sql: "INSERT INTO tag (id, workspaceId, name) VALUES ('g1', 'w', 'Bug'), ('g2', 'w', 'Blog')")
        try db.execute(sql: """
            INSERT INTO task (id, title, status, priority, startDate, endDate, createdAt, updatedAt)
            VALUES ('t', 'x', 'todo', 'low', '2026-01-01', '2026-01-01', 'a', 'a')
            """)
    }
    try store.setTagIds(["g1", "g1", "g2"], for: "t")
    #expect(try store.tagIdsByTask()["t"] == ["g1", "g2"])
    try store.setTagIds(["g2"], for: "t")
    #expect(try store.tagIdsByTask()["t"] == ["g2"])
    #expect(try store.tags().map(\.name) == ["Blog", "Bug"])
}

@Test func editorDraftCarriesTagIds() {
    let t = Task(id: "t", projectId: nil, title: "A", notes: "", status: .todo, priority: .low, dueDate: nil,
                 assigneeId: nil, startDate: "2026-01-01", endDate: "2026-01-01", createdAt: "a", updatedAt: "a",
                 completedAt: nil, deletedAt: nil)
    #expect(TaskDraft(task: t, tagIds: ["g1"]).tagIds == ["g1"])
}
