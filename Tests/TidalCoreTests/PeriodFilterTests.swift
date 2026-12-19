import Foundation
import Testing
@testable import TidalCore

private func task(_ id: String, start: String) -> Task {
    Task(id: id, projectId: nil, title: id, notes: "", status: .todo, priority: .low, dueDate: nil,
         assigneeId: nil, startDate: start, endDate: start, createdAt: "a", updatedAt: "a",
         completedAt: nil, deletedAt: nil)
}

@Test func periodFilterUsesStartDate() {
    let feb = Period(id: "m:2026-02", name: "Feb", startDate: "2026-02-01", endDate: "2026-02-28", custom: false)
    let f = TaskFilter(period: feb)
    #expect(f.matches(task("a", start: "2026-02-28")))
    #expect(!f.matches(task("b", start: "2026-03-01")))
}

@Test func importReadsNestedRuleAndCustomPeriods() throws {
    let json = """
    {"workspaces":[{"id":"w","name":"Tech","archivedAt":null,"periodRule":{"kind":"sprint","sprintDays":14,"sprintStart":"2026-01-05"}}],
     "projects":[],"tasks":[],
     "periods":[{"id":"c1","workspaceId":"w","name":"Launch","startDate":"2026-03-01","endDate":"2026-03-10"}]}
    """
    let db = try Database.inMemory()
    _ = try Importer.run(Data(json.utf8), into: db)
    let w = try TaskStore(db: db).workspaces().first
    #expect(w?.periodRule == PeriodRule(kind: .sprint, sprintDays: 14, sprintStart: "2026-01-05"))
    #expect(try TaskStore(db: db).customPeriods(workspaceId: "w").map(\.name) == ["Launch"])
}
