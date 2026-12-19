import SwiftUI
import TidalCore

/// Every ticket that passes the filter, as a table. Double-click or press Return on a row to open it.
struct ListView: View {
    @Bindable var model: AppModel
    @State private var selection = Set<String>()

    var body: some View {
        Table(model.filtered, selection: $selection) {
            TableColumn("Title") { task in
                Text(task.title).lineLimit(1)
            }
            TableColumn("Status") { task in
                Text(task.status.label).foregroundStyle(.secondary)
            }
            .width(min: 110, ideal: 130)
            TableColumn("Priority") { task in
                Text(task.priority.rawValue.capitalized).foregroundStyle(.secondary)
            }
            .width(min: 80, ideal: 90)
            TableColumn("Project") { task in
                Text(model.projectName(task.projectId) ?? "").foregroundStyle(.secondary)
            }
            .width(min: 100, ideal: 140)
            TableColumn("Due") { task in
                Text(task.dueDate ?? "").foregroundStyle(.secondary).monospacedDigit()
            }
            .width(min: 90, ideal: 100)
        }
        .scrollContentBackground(.hidden)
        .background(Theme.background)
        .contextMenu(forSelectionType: String.self) { _ in
        } primaryAction: { ids in
            guard let id = ids.first else { return }
            if let task = model.tasks.first(where: { $0.id == id }) { model.open(task) }
        }
    }
}
