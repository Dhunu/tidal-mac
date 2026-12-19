import SwiftUI

/// The web tracker's dark palette (src/app/globals.css), so both look the same. Dark only.
enum Theme {
    static let background = Color(hex: 0x08090A)
    static let surface = Color(hex: 0x0F1011)
    static let surface2 = Color(hex: 0x151618)
    static let surface3 = Color(hex: 0x1C1D21)
    static let foreground = Color(hex: 0xEDEDEF)
    static let muted = Color(hex: 0x8A8F98)
    static let faint = Color(hex: 0x5B5F67)
    static let primary = Color(hex: 0x5E6AD2)
    static let destructive = Color(hex: 0xE5484D)
    static let border = Color.white.opacity(0.06)
    static let borderStrong = Color.white.opacity(0.10)

    /// The indigo wash at the top of the sidebar, as the web tracker draws it.
    static let sidebarWash = LinearGradient(
        colors: [primary.opacity(0.18), surface],
        startPoint: .top,
        endPoint: .center
    )
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}
