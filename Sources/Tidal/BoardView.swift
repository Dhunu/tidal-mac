import SwiftUI
import TidalCore

struct BoardView: View {
    @Bindable var model: AppModel

    var body: some View {
        if model.view == .list {
            ListView(model: model)
                .sheet(item: $model.editing) { task in
                    TaskDetailView(model: model, task: task)
                }
        } else {
            board
        }
    }

    private var board: some View {
        ScrollView(.horizontal) {
            HStack(alignment: .top, spacing: 12) {
                ForEach(Status.allCases, id: \.self) { status in
                    ColumnView(model: model, status: status)
                }
            }
            .padding(16)
        }
        .background(Theme.background)
        .sheet(item: $model.editing) { task in
            TaskDetailView(model: model, task: task)
        }
    }
}

struct ColumnView: View {
    let model: AppModel
    let status: Status
    @State private var isTargeted = false

    var body: some View {
        let items = model.tasks(in: status)
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(status.label).font(.headline).foregroundStyle(Theme.foreground)
                Text("\(items.count)").foregroundStyle(Theme.faint).monospacedDigit()
                Spacer()
            }
            .padding(.horizontal, 4)
            ScrollView {
                LazyVStack(spacing: 8) {
                    ForEach(items) { task in
                        CardView(task: task, project: model.projectName(task.projectId),
                                 tags: model.tagNames(for: task))
                            .draggable(task.id)
                            .onTapGesture { model.open(task) }
                    }
                }
            }
        }
        .padding(10)
        .frame(width: 260)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(isTargeted ? Theme.primary.opacity(0.12) : Theme.surface,
                    in: RoundedRectangle(cornerRadius: 12))
        .dropDestination(for: String.self) { ids, _ in
            guard let id = ids.first else { return false }
            model.move(taskId: id, to: status)
            return true
        } isTargeted: { isTargeted = $0 }
    }
}

struct CardView: View {
    let task: Task
    let project: String?
    let tags: [String]

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let project {
                Text(project).font(.caption).foregroundStyle(Theme.muted)
            }
            Text(task.title).font(.body).foregroundStyle(Theme.foreground)
                .fixedSize(horizontal: false, vertical: true)
            HStack(spacing: 6) {
                Text(task.priority.rawValue.capitalized)
                if let due = task.dueDate { Text(due) }
            }
            .font(.caption)
            .foregroundStyle(Theme.muted)
            if !tags.isEmpty {
                Text(tags.joined(separator: " · "))
                    .font(.caption2)
                    .foregroundStyle(Theme.muted)
                    .lineLimit(1)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.surface2, in: RoundedRectangle(cornerRadius: 8))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(Theme.borderStrong))
    }
}
