import AppKit
import SwiftUI
import TidalCore

@main
struct TidalApp: App {
    @State private var model: AppModel?
    @State private var startupError: String?
    @AppStorage(Preference.showMenuBar) private var showMenuBar = true

    var body: some Scene {
        WindowGroup("Tidal", id: mainWindowId) {
            Group {
                if let model {
                    ContentView(model: model)
                        .preferredColorScheme(.dark)
                        .tint(Theme.primary)
                } else if let startupError {
                    Text(startupError).foregroundStyle(.red).padding()
                } else {
                    ProgressView()
                }
            }
            .frame(minWidth: 900, minHeight: 560)
            .task {
                do {
                    model = AppModel(store: try AppModel.defaultStore())
                    if let path = Snapshot.requestedPath(), let model {
                        _ = Snapshot.write(model, to: path)
                        NSApplication.shared.terminate(nil)
                    }
                } catch {
                    startupError = "Could not open the database: \(error.localizedDescription)"
                }
            }
        }

        MenuBarExtra(isInserted: $showMenuBar) {
            MenuBarContent(model: model)
        } label: {
            MenuBarLabel(model: model)
        }

        Settings {
            SettingsView(model: model)
                .preferredColorScheme(.dark)
                .tint(Theme.primary)
        }
    }
}
