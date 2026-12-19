import SwiftUI
import TidalCore

struct ContentView: View {
    @Bindable var model: AppModel

    var body: some View {
        NavigationSplitView {
            List(selection: $model.selectedProjectId) {
                Text("All projects").tag(String?.none)
                ForEach(model.workspaces) { workspace in
                    Section(workspace.name) {
                        ForEach(model.projects(in: workspace)) { project in
                            Text(project.name).tag(Optional(project.id))
                        }
                    }
                }
            }
            .navigationSplitViewColumnWidth(min: 180, ideal: 220)
        } detail: {
            BoardView(model: model)
                .navigationTitle(model.projectName(model.selectedProjectId) ?? "All projects")
                .searchable(text: $model.query, prompt: "Search tickets")
                .toolbar {
                    ToolbarItem {
                        Picker("View", selection: $model.view) {
                            ForEach(ViewMode.allCases) { Text($0.label).tag($0) }
                        }
                        .pickerStyle(.segmented)
                    }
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
