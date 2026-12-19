import Foundation
import Testing
@testable import TidalCore

@Test func blankTaskHasUniqueIdAndDefaults() {
    let a = Task.blank(projectId: "p", now: "2026-05-01T10:00:00Z", today: "2026-05-01")
    let b = Task.blank(projectId: "p", now: "2026-05-01T10:00:00Z", today: "2026-05-01")
    #expect(a.id != b.id)
    #expect(a.status == .todo)
    #expect(a.priority == .medium)
    #expect(a.startDate == "2026-05-01")
    #expect(a.projectId == "p")
}
