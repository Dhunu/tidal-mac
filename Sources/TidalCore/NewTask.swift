import Foundation

extension Task {
    /// A new ticket in the To do column, not yet saved. The id is a random UUID, so it never clashes with imported cu_ ids.
    /// Dates use the local day, the same day the sidebar's periods use.
    public static func blank(projectId: String?, status: Status = .todo, now: String, today: String = Periods.today()) -> Task {
        Task(id: UUID().uuidString, projectId: projectId, title: "New ticket", notes: "", status: status,
             priority: .medium, dueDate: nil, assigneeId: nil, startDate: today, endDate: today,
             createdAt: now, updatedAt: now, completedAt: nil, deletedAt: nil)
    }
}
