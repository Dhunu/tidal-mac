import Foundation
import Testing
@testable import TidalCore

private let fixture = """
{
  "workspaces": [{"id": "w1", "orgId": "o", "name": "Tech", "archivedAt": null, "periodRule": {"kind": "month", "sprintDays": 14, "sprintStart": null}}],
  "projects": [{"id": "p1", "workspaceId": "w1", "name": "Web", "color": "violet"}],
  "tasks": [{
    "id": "cu_1", "projectId": "p1", "title": "Fix it", "notes": "", "status": "doing",
    "priority": "high", "dueDate": "2026-02-01", "parentId": null, "assigneeId": null,
    "startDate": "2026-01-01", "endDate": "2026-01-02", "tagIds": [],
    "createdAt": "2026-01-01T00:00:00.000Z", "updatedAt": "2026-01-03T00:00:00.000Z", "completedAt": null
  }]
}
"""

@Test func importsWorkspacesProjectsAndTasks() throws {
    let db = try Database.inMemory()
    let counts = try Importer.run(Data(fixture.utf8), into: db)
    #expect(counts == ImportCounts(workspaces: 1, projects: 1, tasks: 1))
    let task = try TaskStore(db: db).live().first
    #expect(task?.id == "cu_1")
    #expect(task?.status == .doing)
    #expect(task?.dueDate == "2026-02-01")
}

@Test func rerunningTheImportDoesNotDuplicate() throws {
    let db = try Database.inMemory()
    _ = try Importer.run(Data(fixture.utf8), into: db)
    _ = try Importer.run(Data(fixture.utf8), into: db)
    #expect(try TaskStore(db: db).live().count == 1)
}
