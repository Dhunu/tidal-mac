import Foundation
import Testing
@testable import TidalCore

@Test func badInputGivesNoPeriodsAndNoCrash() {
    #expect(Periods.automatic(PeriodRule(kind: .month), from: "2026-06-01", to: "2026-01-01").isEmpty)
    #expect(Periods.automatic(PeriodRule(kind: .month), from: "not-a-date", to: "2026-01-01").isEmpty)
    #expect(Periods.automatic(PeriodRule(kind: .quarter), from: "2026-13-01", to: "2026-02-01").isEmpty)
    let badAnchor = PeriodRule(kind: .sprint, sprintDays: 14, sprintStart: "2026-02-30")
    #expect(Periods.automatic(badAnchor, from: "2026-01-01", to: "2026-02-01").isEmpty)
    let zeroDays = PeriodRule(kind: .sprint, sprintDays: 0, sprintStart: "2026-01-01")
    #expect(Periods.automatic(zeroDays, from: "2026-01-01", to: "2026-02-01").isEmpty)
}

@Test func signedOrNonDigitDatesAreRefused() {
    #expect(!TaskDraft.isIsoDate("+026-01-+1"))
    #expect(!TaskDraft.isIsoDate("2026-0a-01"))
    #expect(TaskDraft.isIsoDate("2026-01-01"))
}
