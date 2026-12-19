import AppKit
import SwiftUI

/// The menu bar item: the open count, and a short menu. Works before the database has loaded.
struct MenuBarLabel: View {
    let model: AppModel?

    var body: some View {
        if let model, model.openCount > 0 {
            Text("\(model.openCount)")
        } else {
            Image(systemName: "checklist")
        }
    }
}

struct MenuBarContent: View {
    let model: AppModel?

    var body: some View {
        if let model {
            Text("\(model.openCount) open tickets")
            Divider()
            Button("New ticket") {
                showWindow()
                model.editing = model.addTask()
            }
            .keyboardShortcut("n")
            Button("Show Tidal") { showWindow() }
        } else {
            Text("Starting…")
        }
        Divider()
        Button("Quit Tidal") { NSApplication.shared.terminate(nil) }
            .keyboardShortcut("q")
    }

    /// Brings the main window forward, or reopens it if it was closed.
    private func showWindow() {
        NSApplication.shared.activate(ignoringOtherApps: true)
        if let window = NSApplication.shared.windows.first(where: { $0.canBecomeMain }) {
            window.makeKeyAndOrderFront(nil)
        }
    }
}
