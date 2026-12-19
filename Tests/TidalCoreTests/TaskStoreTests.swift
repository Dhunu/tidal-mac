import Foundation
import GRDB
import Testing
@testable import TidalCore

private func sample(id: String = "t1", status: Status = .todo, updated: String = "2026-01-01T00:00:00Z") -> Task {
    Task(id: id, projectId: nil, title: "Ticket \(id)", notes: "", status: status, priority: .medium,
         dueDate: nil, assigneeId: nil, startDate: "2026-01-01", endDate: "2026-01-02",
         createdAt: updated, updatedAt: updated, completedAt: nil, deletedAt: nil)
}

@Test func savesAndReadsTask() throws {
    let store = TaskStore(db: try Database.inMemory())
    try store.save(sample())
    let tasks = try store.live()
    #expect(tasks.count == 1)
    #expect(tasks.first?.title == "Ticket t1")
    #expect(tasks.first?.status == .todo)
}

@Test func listsNewestFirst() throws {
    let store = TaskStore(db: try Database.inMemory())
    try store.save(sample(id: "old", updated: "2026-01-01T00:00:00Z"))
    try store.save(sample(id: "new", updated: "2026-02-01T00:00:00Z"))
    #expect(try store.live().map(\.id) == ["new", "old"])
}

@Test func deleteIsSoftAndHidesTheTask() throws {
    let db = try Database.inMemory()
    let store = TaskStore(db: db)
    try store.save(sample())
    try store.delete(id: "t1", at: "2026-03-01T00:00:00Z")
    #expect(try store.live().isEmpty)
    let kept = try db.read { try Int.fetchOne($0, sql: "SELECT COUNT(*) FROM task WHERE deletedAt IS NOT NULL") }
    #expect(kept == 1)
}

@Test func rejectsUnknownStatusInDatabase() throws {
    let db = try Database.inMemory()
    #expect(throws: (any Error).self) {
        try db.write { try $0.execute(sql: "INSERT INTO workspace (id, name) VALUES ('w', 'W')") }
        try db.write { try $0.execute(sql: """
            INSERT INTO task (id, title, status, priority, startDate, endDate, createdAt, updatedAt)
            VALUES ('x', 'x', 'nope', 'low', '2026-01-01', '2026-01-01', 'a', 'a')
            """) }
    }
}
