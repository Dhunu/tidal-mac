import Foundation

/// Board order, left to right. Matches the web tracker's STATUSES.
public enum Status: String, CaseIterable, Codable, Sendable {
    case todo, doing, review, devdone, qa, hold, done
}

public enum Priority: String, CaseIterable, Codable, Sendable {
    case low, medium, high, urgent
}

public struct Workspace: Identifiable, Codable, Hashable, Sendable {
    public var id: String
    public var name: String
    public var archivedAt: String?
    public var periodKind: PeriodKind
    public var sprintDays: Int
    public var sprintStart: String?

    public var periodRule: PeriodRule {
        PeriodRule(kind: periodKind, sprintDays: sprintDays, sprintStart: sprintStart)
    }
}

public struct Project: Identifiable, Codable, Hashable, Sendable {
    public var id: String
    public var workspaceId: String
    public var name: String
    public var color: String
    public var deletedAt: String?
}

public struct Task: Identifiable, Codable, Hashable, Sendable {
    public var id: String
    public var projectId: String?
    public var title: String
    public var notes: String
    public var status: Status
    public var priority: Priority
    /// YYYY-MM-DD, or nil.
    public var dueDate: String?
    public var assigneeId: String?
    public var startDate: String
    public var endDate: String
    public var createdAt: String
    public var updatedAt: String
    public var completedAt: String?
    public var deletedAt: String?
}

extension Status {
    /// The column title, as the web tracker shows it.
    public var label: String {
        switch self {
        case .todo: "To do"
        case .doing: "In progress"
        case .review: "Design review"
        case .devdone: "Dev done"
        case .qa: "In QA"
        case .hold: "On hold"
        case .done: "Done"
        }
    }
}
