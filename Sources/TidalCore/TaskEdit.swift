import Foundation

/// The fields a person can change in the ticket editor. `apply` checks them and writes them onto a task.
public struct TaskDraft: Equatable, Sendable {
    public var title: String
    public var notes: String
    public var status: Status
    public var priority: Priority
    /// YYYY-MM-DD, or nil for no due date.
    public var dueDate: String?
    public var projectId: String?
    /// Tag ids on the ticket. Saved in the tag link table, not on the task row.
    public var tagIds: [String]

    public init(title: String, notes: String, status: Status, priority: Priority, dueDate: String?,
                projectId: String?, tagIds: [String] = []) {
        self.title = title
        self.notes = notes
        self.status = status
        self.priority = priority
        self.dueDate = dueDate
        self.projectId = projectId
        self.tagIds = tagIds
    }

    public init(task: Task, tagIds: [String]) {
        self.init(title: task.title, notes: task.notes, status: task.status, priority: task.priority,
                  dueDate: task.dueDate, projectId: task.projectId, tagIds: tagIds)
    }

    public enum Problem: Error, Equatable {
        case titleRequired
        case titleTooLong
        case notesTooLong
        case badDate
    }

    /// Returns the task with this draft applied. Throws if a field is invalid; the task is not changed.
    public func apply(to task: Task, now: String) throws -> Task {
        let title = self.title.trimmingCharacters(in: .whitespacesAndNewlines)
        if title.isEmpty { throw Problem.titleRequired }
        if title.count > 200 { throw Problem.titleTooLong }
        if notes.count > 5000 { throw Problem.notesTooLong }
        if let dueDate, !Self.isIsoDate(dueDate) { throw Problem.badDate }

        var next = task
        next.title = title
        next.notes = notes
        next.priority = priority
        next.dueDate = dueDate
        next.projectId = projectId
        if status != task.status {
            next.status = status
            next.completedAt = status == .done ? now : nil
        }
        next.updatedAt = now
        return next
    }

    /// A real calendar date in YYYY-MM-DD form (rejects 2026-02-30).
    public static func isIsoDate(_ s: String) -> Bool {
        let parts = s.split(separator: "-", omittingEmptySubsequences: false)
        guard parts.count == 3, parts[0].count == 4, parts[1].count == 2, parts[2].count == 2,
              parts.allSatisfy({ $0.allSatisfy { $0.isASCII && $0.isNumber } }),
              let y = Int(parts[0]), let m = Int(parts[1]), let d = Int(parts[2]) else { return false }
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let comps = DateComponents(year: y, month: m, day: d)
        guard let date = cal.date(from: comps) else { return false }
        let back = cal.dateComponents([.year, .month, .day], from: date)
        return back.year == y && back.month == m && back.day == d
    }
}
