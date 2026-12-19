import SwiftUI
import TidalCore

struct ContentView: View {
    @Bindable var model: AppModel

    var body: some View {
        NavigationSplitView {
            List(selection: $model.selectedProjectId) {
                Text("All projects").tag(String?.none)
                Section("Projects") {
                    ForEach(model.projects) { project in
                        Text(project.name).tag(Optional(project.id))
                    }
                }
            }
            .navigationSplitViewColumnWidth(min: 180, ideal: 220)
        } detail: {
            BoardView(model: model)
                .navigationTitle(model.projectName(model.selectedProjectId) ?? "All projects")
                .toolbar {
                    ToolbarItem {
                        Button {
                            model.editing = model.addTask()
                        } label: {
                            Label("New ticket", systemImage: "plus")
                        }
                        .keyboardShortcut("n")
                    }
                }
        }
    }
}
