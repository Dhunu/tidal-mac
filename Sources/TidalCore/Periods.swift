import Foundation

/// Time periods for the sidebar and the ticket filter. Ported from the web tracker's src/lib/periods.ts.
/// Dates are YYYY-MM-DD and use UTC, so no time zone shifts a day.
public enum PeriodKind: String, CaseIterable, Codable, Sendable {
    case month, quarter, sprint
}

public struct PeriodRule: Equatable, Sendable {
    public var kind: PeriodKind
    /// Sprint length in days (7 to 60). Monthly and quarterly ignore it.
    public var sprintDays: Int
    /// First day of sprint 1, or nil until an admin sets it.
    public var sprintStart: String?

    public init(kind: PeriodKind = .month, sprintDays: Int = 14, sprintStart: String? = nil) {
        self.kind = kind
        self.sprintDays = sprintDays
        self.sprintStart = sprintStart
    }
}

public struct Period: Identifiable, Hashable, Sendable {
    public var id: String
    public var name: String
    public var startDate: String
    public var endDate: String
    public var custom: Bool
}

public enum Periods {
    static let utc: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        return c
    }()

    static func date(_ iso: String) -> Date? {
        let p = iso.split(separator: "-").compactMap { Int($0) }
        guard p.count == 3 else { return nil }
        return utc.date(from: DateComponents(year: p[0], month: p[1], day: p[2]))
    }

    static func iso(_ date: Date) -> String {
        let c = utc.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }

    public static func addDays(_ iso: String, _ days: Int) -> String {
        guard let d = date(iso), let next = utc.date(byAdding: .day, value: days, to: d) else { return iso }
        return self.iso(next)
    }

    /// Whole days from `a` to `b` (negative when `b` is earlier).
    public static func daysBetween(_ a: String, _ b: String) -> Int {
        guard let x = date(a), let y = date(b) else { return 0 }
        return utc.dateComponents([.day], from: x, to: y).day ?? 0
    }

    static func monthStart(_ iso: String) -> String { String(iso.prefix(7)) + "-01" }

    static func monthEnd(_ iso: String) -> String {
        let p = iso.split(separator: "-").compactMap { Int($0) }
        guard p.count == 3, (1...12).contains(p[1]),
              let first = utc.date(from: DateComponents(year: p[0], month: p[1], day: 1)),
              let days = utc.range(of: .day, in: .month, for: first)?.count else { return iso }
        return String(format: "%04d-%02d-%02d", p[0], p[1], days)
    }

    /// Floor division that rounds toward negative infinity, like Math.floor in the web code.
    static func floorDiv(_ a: Int, _ b: Int) -> Int {
        a >= 0 ? a / b : -((-a + b - 1) / b)
    }

    static let monthNames = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]

    /// The automatic periods that overlap [from, to], in date order.
    public static func automatic(_ rule: PeriodRule, from: String, to: String) -> [Period] {
        // Bad input gives no periods, never a crash: both ends must be real dates and in order.
        guard let lo = date(from), let hi = date(to), lo <= hi else { return [] }
        var out: [Period] = []
        switch rule.kind {
        case .month:
            var cursor = monthStart(from)
            while cursor <= to {
                let p = cursor.split(separator: "-").compactMap { Int($0) }
                let end = monthEnd(cursor)
                guard (1...12).contains(p[1]) else { break }
                out.append(Period(id: "m:\(cursor.prefix(7))", name: "\(monthNames[p[1] - 1]) \(p[0])",
                                  startDate: cursor, endDate: end, custom: false))
                cursor = addDays(end, 1)
            }
        case .quarter:
            func quarterIndex(_ iso: String) -> Int {
                let p = iso.split(separator: "-").compactMap { Int($0) }
                return p[0] * 4 + (p[1] - 1) / 3
            }
            for q in quarterIndex(from)...quarterIndex(to) {
                let y = Int(floorDiv(q, 4)), n = q - y * 4 + 1
                let start = String(format: "%04d-%02d-01", y, (n - 1) * 3 + 1)
                let end = monthEnd(String(format: "%04d-%02d-01", y, n * 3))
                out.append(Period(id: "q:\(y)-Q\(n)", name: "Q\(n) \(y)", startDate: start, endDate: end, custom: false))
            }
        case .sprint:
            guard let anchor = rule.sprintStart, TaskDraft.isIsoDate(anchor), (1...366).contains(rule.sprintDays) else { break }
            let days = rule.sprintDays
            let first = floorDiv(daysBetween(anchor, from), days)
            let last = floorDiv(daysBetween(anchor, to), days)
            for k in first...last {
                let start = addDays(anchor, k * days)
                out.append(Period(id: "s:\(start)", name: "Sprint \(k + 1)", startDate: start,
                                  endDate: addDays(start, days - 1), custom: false))
            }
        }
        return out
    }

    /// What the sidebar lists: automatic periods and custom ones around `today`, sorted by start date.
    public static func sidebar(_ rule: PeriodRule, custom: [StoredPeriod], today: String) -> [Period] {
        let auto = automatic(rule, from: addDays(today, -90), to: addDays(today, 180))
        let extra = custom.map { Period(id: $0.id, name: $0.name, startDate: $0.startDate, endDate: $0.endDate, custom: true) }
        return (extra + auto).sorted { a, b in
            a.startDate != b.startDate ? a.startDate < b.startDate : (a.custom && !b.custom)
        }
    }

    /// Hides automatic periods that ended more than a month ago. Custom periods always show.
    public static func visible(_ periods: [Period], today: String) -> [Period] {
        let cutoff = addDays(today, -31)
        return periods.filter { $0.custom || $0.endDate >= cutoff }
    }

    /// Today's date in the local time zone, as YYYY-MM-DD.
    public static func today(_ now: Date = .now) -> String {
        let c = Calendar.current.dateComponents([.year, .month, .day], from: now)
        return String(format: "%04d-%02d-%02d", c.year ?? 0, c.month ?? 0, c.day ?? 0)
    }
}
