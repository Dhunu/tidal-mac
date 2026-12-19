import Foundation

/// Which tickets the board and list show: one project (or all) and a text search over title and notes.
public struct TaskFilter: Equatable, Sendable {
    public var projectId: String?
    public var period: Period?
    public var query: String

    public init(projectId: String? = nil, period: Period? = nil, query: String = "") {
        self.projectId = projectId
        self.period = period
        self.query = query
    }

    public func matches(_ task: Task) -> Bool {
        if let projectId, task.projectId != projectId { return false }
        // A ticket belongs to the period that holds its start date, as in the tracker.
        if let period, task.startDate < period.startDate || task.startDate > period.endDate { return false }
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        if q.isEmpty { return true }
        return task.title.localizedCaseInsensitiveContains(q) || task.notes.localizedCaseInsensitiveContains(q)
    }
}
