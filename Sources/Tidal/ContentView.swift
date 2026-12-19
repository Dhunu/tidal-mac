import SwiftUI
import TidalCore

struct ContentView: View {
    @Bindable var model: AppModel

    var body: some View {
        NavigationSplitView {
            List(selection: $model.selection) {
                Text("All tickets").tag(SidebarItem.all)
                ForEach(model.workspaces) { workspace in
                    Section(workspace.name) {
                        ForEach(model.projects(in: workspace)) { project in
                            Text(project.name).tag(SidebarItem.project(project.id))
                        }
                        ForEach(model.periods(in: workspace)) { period in
                            Label(period.name, systemImage: "calendar")
                                .tag(SidebarItem.period(workspaceId: workspace.id, period))
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.sidebarWash)
            .navigationSplitViewColumnWidth(min: 180, ideal: 220)
        } detail: {
            BoardView(model: model)
                .navigationTitle(model.title)
                .toolbarBackground(Theme.background, for: .windowToolbar)
                .searchable(text: $model.query, prompt: "Search tickets")
                .alert("Something went wrong", isPresented: Binding(
                    get: { model.error != nil },
                    set: { if !$0 { model.clearError() } }
                )) {
                    Button("OK") {}
                } message: {
                    Text(model.error ?? "")
                }
                .toolbar {
                    ToolbarItem {
                        Picker("View", selection: $model.view) {
                            ForEach(ViewMode.allCases) { Text($0.label).tag($0) }
                        }
                        .pickerStyle(.segmented)
                    }
                    ToolbarItem {
                        Button {
                            model.beginNewTask()
                        } label: {
                            Label("New ticket", systemImage: "plus")
                        }
                        .keyboardShortcut("n")
                    }
                }
        }
    }
}
