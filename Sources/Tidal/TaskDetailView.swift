import SwiftUI
import TidalCore

struct TaskDetailView: View {
    let model: AppModel
    let task: Task
    @Environment(\.dismiss) private var dismiss
    @State private var draft: TaskDraft
    @State private var hasDue: Bool
    @State private var problem: String?

    init(model: AppModel, task: Task) {
        self.model = model
        self.task = task
        _draft = State(initialValue: TaskDraft(task: task, tagIds: model.tagIdsByTask[task.id] ?? []))
        _hasDue = State(initialValue: task.dueDate != nil)
    }

    var body: some View {
        Form {
            TextField("Title", text: $draft.title)
            TextField("Notes", text: $draft.notes, axis: .vertical)
                .lineLimit(3...8)
            Picker("Status", selection: $draft.status) {
                ForEach(Status.allCases, id: \.self) { Text($0.label).tag($0) }
            }
            Picker("Priority", selection: $draft.priority) {
                ForEach(Priority.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
            }
            Picker("Project", selection: $draft.projectId) {
                Text("None").tag(String?.none)
                ForEach(model.projects) { Text($0.name).tag(Optional($0.id)) }
            }
            Toggle("Due date", isOn: $hasDue)
            if hasDue {
                TextField("YYYY-MM-DD", text: Binding(
                    get: { draft.dueDate ?? "" },
                    set: { draft.dueDate = $0 }
                ))
            }
            if !model.tags.isEmpty {
                Section("Tags") {
                    ForEach(model.tags) { tag in
                        Toggle(tag.name, isOn: Binding(
                            get: { draft.tagIds.contains(tag.id) },
                            set: { on in
                                if on { draft.tagIds.append(tag.id) }
                                else { draft.tagIds.removeAll { $0 == tag.id } }
                            }
                        ))
                    }
                }
            }
            if let problem {
                Text(problem).foregroundStyle(.red).font(.callout)
            }
        }
        .formStyle(.grouped)
        .frame(width: 460)
        .padding()
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Cancel") { dismiss() }
            }
            ToolbarItem(placement: .destructiveAction) {
                Button(model.editingIsNew ? "Discard" : "Delete", role: .destructive) {
                    if model.editingIsNew {
                        model.editing = nil
                    } else if !model.delete(task) {
                        problem = "The ticket was not deleted. Try again."
                    }
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Save") { save() }
                    .keyboardShortcut(.defaultAction)
            }
        }
    }

    private func save() {
        var final = draft
        if !hasDue { final.dueDate = nil }
        do {
            try model.save(task, with: final)
        } catch let error as TaskDraft.Problem {
            problem = Self.message(for: error)
        } catch {
            problem = "Could not save: \(error.localizedDescription)"
        }
    }

    static func message(for problem: TaskDraft.Problem) -> String {
        switch problem {
        case .titleRequired: "Give the ticket a title."
        case .titleTooLong: "Use 200 characters or fewer for the title."
        case .notesTooLong: "Use 5000 characters or fewer for the notes."
        case .badDate: "Use a real date in the form YYYY-MM-DD."
        }
    }
}
