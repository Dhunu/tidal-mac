import AppKit
import SwiftUI

/// The menu bar item: the open count, and a short menu. Works before the database has loaded.
/// The id of the main window, used to reopen it from the menu bar.
let mainWindowId = "main"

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
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        if let model {
            Text("\(model.openCount) open tickets")
            Divider()
            Button("New ticket") {
                showWindow()
                model.beginNewTask()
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
        openWindow(id: mainWindowId)
    }
}
