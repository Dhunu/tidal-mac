import AppKit
import SwiftUI

/// Draws the main window to a PNG without needing screen-recording permission.
/// Run with `Tidal --snapshot <file.png>`; the app writes the image and exits.
@MainActor
enum Snapshot {
    static func requestedPath() -> String? {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "--snapshot"), args.indices.contains(i + 1) else { return nil }
        return args[i + 1]
    }

    /// Hosts the view in an off-screen window, lets it lay out, and captures what it drew.
    static func write(_ model: AppModel, to path: String) -> Bool {
        let size = NSSize(width: 1200, height: 760)
        let root = ContentView(model: model)
            .frame(width: size.width, height: size.height)
            .preferredColorScheme(.dark)
            .tint(Theme.primary)
        let host = NSHostingView(rootView: root)
        host.frame = NSRect(origin: .zero, size: size)
        let window = NSWindow(contentRect: host.frame, styleMask: [.titled, .resizable], backing: .buffered, defer: false)
        window.contentView = host
        window.appearance = NSAppearance(named: .darkAqua)
        window.orderFront(nil)
        host.layoutSubtreeIfNeeded()
        // Give SwiftUI a few passes to settle the split view and lists before capturing.
        RunLoop.main.run(until: Date(timeIntervalSinceNow: 1.0))
        host.layoutSubtreeIfNeeded()
        guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return false }
        host.cacheDisplay(in: host.bounds, to: rep)
        guard let png = rep.representation(using: .png, properties: [:]) else { return false }
        window.orderOut(nil)
        return (try? png.write(to: URL(fileURLWithPath: path))) != nil
    }
}
