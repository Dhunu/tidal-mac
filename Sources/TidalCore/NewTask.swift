import Foundation

extension Task {
    /// A new ticket in the To do column. The id is a random UUID, so it never clashes with imported cu_ ids.
    public static func blank(projectId: String?, status: Status = .todo, now: String) -> Task {
        Task(id: UUID().uuidString, projectId: projectId, title: "New ticket", notes: "", status: status,
             priority: .medium, dueDate: nil, assigneeId: nil, startDate: String(now.prefix(10)),
             endDate: String(now.prefix(10)), createdAt: now, updatedAt: now, completedAt: nil, deletedAt: nil)
    }
}
