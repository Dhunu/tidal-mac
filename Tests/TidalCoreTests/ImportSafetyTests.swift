import Foundation
import GRDB
import Testing
@testable import TidalCore

private func export(title: String, updated: String, tagIds: String) -> Data {
    Data("""
    {"workspaces":[{"id":"w","name":"W","archivedAt":null,"periodRule":{"kind":"month","sprintDays":14,"sprintStart":null}}],
     "projects":[{"id":"p","workspaceId":"w","name":"P","color":"violet"}],
     "tasks":[{"id":"t","projectId":"p","title":"\(title)","notes":"","status":"todo","priority":"low","dueDate":null,
               "parentId":null,"assigneeId":null,"startDate":"2026-01-01","endDate":"2026-01-01","tagIds":\(tagIds),
               "createdAt":"2026-01-01T00:00:00.000Z","updatedAt":"\(updated)","completedAt":null}],
     "tags":[{"id":"g","workspaceId":"w","name":"Bug"}]}
    """.utf8)
}

@Test func reimportKeepsLocalEditMadeAfterTheExport() throws {
    let db = try Database.inMemory()
    _ = try Importer.run(export(title: "Old", updated: "2026-01-02T00:00:00.000Z", tagIds: "[]"), into: db)
    var t = try TaskStore(db: db).live().first!
    t.title = "Edited here"
    t.updatedAt = "2026-02-01T00:00:00Z"
    try TaskStore(db: db).save(t)
    _ = try Importer.run(export(title: "Old", updated: "2026-01-02T00:00:00.000Z", tagIds: "[]"), into: db)
    #expect(try TaskStore(db: db).live().first?.title == "Edited here")
}

@Test func reimportDoesNotReviveLocallyDeletedTicket() throws {
    let db = try Database.inMemory()
    _ = try Importer.run(export(title: "Old", updated: "2026-01-02T00:00:00.000Z", tagIds: "[]"), into: db)
    try TaskStore(db: db).delete(id: "t", at: "2026-02-01T00:00:00Z")
    _ = try Importer.run(export(title: "Old", updated: "2026-01-02T00:00:00.000Z", tagIds: "[]"), into: db)
    #expect(try TaskStore(db: db).live().isEmpty)
}

@Test func reimportWithoutTagIdsKeepsExistingTags() throws {
    let db = try Database.inMemory()
    _ = try Importer.run(export(title: "Old", updated: "2026-01-02T00:00:00.000Z", tagIds: "[\"g\"]"), into: db)
    _ = try Importer.run(export(title: "Old", updated: "2026-01-02T00:00:00.000Z", tagIds: "null"), into: db)
    #expect(try TaskStore(db: db).tagIdsByTask()["t"] == ["g"])
}

@Test func reimportUpdatesUntouchedTicketsFromTheTracker() throws {
    let db = try Database.inMemory()
    _ = try Importer.run(export(title: "Old", updated: "2026-01-02T00:00:00.000Z", tagIds: "[]"), into: db)
    _ = try Importer.run(export(title: "New title", updated: "2026-01-05T00:00:00.000Z", tagIds: "[]"), into: db)
    #expect(try TaskStore(db: db).live().first?.title == "New title")
}
