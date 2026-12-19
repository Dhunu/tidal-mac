import Foundation
import Testing
@testable import TidalCore

private func task(_ title: String, project: String?, notes: String = "") -> Task {
    Task(id: title, projectId: project, title: title, notes: notes, status: .todo, priority: .low,
         dueDate: nil, assigneeId: nil, startDate: "2026-01-01", endDate: "2026-01-01",
         createdAt: "a", updatedAt: "a", completedAt: nil, deletedAt: nil)
}

@Test func filtersByProject() {
    let f = TaskFilter(projectId: "p1")
    #expect(f.matches(task("a", project: "p1")))
    #expect(!f.matches(task("b", project: "p2")))
    #expect(TaskFilter().matches(task("c", project: nil)))
}

@Test func searchIsCaseInsensitiveAndChecksNotes() {
    let f = TaskFilter(query: "  LOGIN ")
    #expect(f.matches(task("Fix login page", project: nil)))
    #expect(f.matches(task("Other", project: nil, notes: "the login flow")))
    #expect(!f.matches(task("Other", project: nil)))
}
