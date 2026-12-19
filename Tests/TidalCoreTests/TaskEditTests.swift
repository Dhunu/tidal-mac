import Foundation
import Testing
@testable import TidalCore

private func base(status: Status = .todo) -> Task {
    Task(id: "t", projectId: nil, title: "Old", notes: "", status: status, priority: .low,
         dueDate: nil, assigneeId: nil, startDate: "2026-01-01", endDate: "2026-01-01",
         createdAt: "a", updatedAt: "a", completedAt: nil, deletedAt: nil)
}

private func draft(title: String = "New", status: Status = .todo, due: String? = nil) -> TaskDraft {
    TaskDraft(title: title, notes: "n", status: status, priority: .high, dueDate: due, projectId: nil)
}

@Test func appliesEditsAndTrimsTitle() throws {
    let out = try draft(title: "  Ship it  ", due: "2026-03-01").apply(to: base(), now: "now")
    #expect(out.title == "Ship it")
    #expect(out.priority == .high)
    #expect(out.dueDate == "2026-03-01")
    #expect(out.updatedAt == "now")
}

@Test func completingSetsCompletedAtAndReopeningClearsIt() throws {
    let done = try draft(status: .done).apply(to: base(), now: "now")
    #expect(done.completedAt == "now")
    let reopened = try draft(status: .doing).apply(to: done, now: "later")
    #expect(reopened.completedAt == nil)
}

@Test func rejectsEmptyTitleAndKeepsTaskUnchanged() {
    #expect(throws: TaskDraft.Problem.titleRequired) {
        try draft(title: "   ").apply(to: base(), now: "now")
    }
}

@Test func rejectsImpossibleDates() {
    #expect(TaskDraft.isIsoDate("2026-02-28"))
    #expect(!TaskDraft.isIsoDate("2026-02-30"))
    #expect(!TaskDraft.isIsoDate("2026-13-01"))
    #expect(!TaskDraft.isIsoDate("26-01-01"))
    #expect(throws: TaskDraft.Problem.badDate) {
        try draft(due: "2026-02-30").apply(to: base(), now: "now")
    }
}
