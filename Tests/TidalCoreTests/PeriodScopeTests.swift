import Foundation
import Testing
@testable import TidalCore

@Test func periodOnlyMatchesItsWorkspacesProjects() {
    let feb = Period(id: "m:2026-02", name: "Feb", startDate: "2026-02-01", endDate: "2026-02-28", custom: false)
    let inWorkspaceA = Task(id: "a", projectId: "pa", title: "a", notes: "", status: .todo, priority: .low, dueDate: nil,
                            assigneeId: nil, startDate: "2026-02-10", endDate: "2026-02-10", createdAt: "x", updatedAt: "x",
                            completedAt: nil, deletedAt: nil)
    var inWorkspaceB = inWorkspaceA
    inWorkspaceB.id = "b"
    inWorkspaceB.projectId = "pb"
    let f = TaskFilter(period: feb, periodProjectIds: ["pa"])
    #expect(f.matches(inWorkspaceA))
    #expect(!f.matches(inWorkspaceB))
}
