import Foundation
import Testing
@testable import TidalCore

@Test func monthsCoverTheWindowWithRealEnds() {
    let months = Periods.automatic(PeriodRule(kind: .month), from: "2026-01-15", to: "2026-03-02")
    #expect(months.map(\.name) == ["Jan 2026", "Feb 2026", "Mar 2026"])
    #expect(months[1].startDate == "2026-02-01")
    #expect(months[1].endDate == "2026-02-28")
}

@Test func quartersCrossTheYearBoundary() {
    let q = Periods.automatic(PeriodRule(kind: .quarter), from: "2025-11-01", to: "2026-02-10")
    #expect(q.map(\.name) == ["Q4 2025", "Q1 2026"])
    #expect(q[0].endDate == "2025-12-31")
    #expect(q[1].startDate == "2026-01-01")
}

@Test func sprintsCountFromTheAnchorIncludingBeforeIt() {
    let rule = PeriodRule(kind: .sprint, sprintDays: 14, sprintStart: "2026-01-05")
    let s = Periods.automatic(rule, from: "2025-12-25", to: "2026-01-06")
    #expect(s.map(\.name) == ["Sprint 0", "Sprint 1"])
    #expect(s[0].startDate == "2025-12-22")
    #expect(s[0].endDate == "2026-01-04")
    #expect(s[1].startDate == "2026-01-05")
}

@Test func sprintsNeedAnAnchor() {
    #expect(Periods.automatic(PeriodRule(kind: .sprint), from: "2026-01-01", to: "2026-02-01").isEmpty)
}

@Test func sidebarHidesOldAutomaticPeriodsButKeepsCustom() {
    let rule = PeriodRule(kind: .month)
    let custom = [StoredPeriod(id: "c", workspaceId: "w", name: "Launch", startDate: "2025-01-01", endDate: "2025-01-05")]
    let all = Periods.sidebar(rule, custom: custom, today: "2026-06-15")
    let shown = Periods.visible(all, today: "2026-06-15")
    #expect(shown.contains { $0.name == "Launch" })
    #expect(!shown.contains { $0.name == "Jan 2026" })
    #expect(shown.contains { $0.name == "Jun 2026" })
}
