import SwiftUI

struct SettingsView: View {
    let model: AppModel?
    @AppStorage(Preference.showDockBadge) private var showDockBadge = true
    @AppStorage(Preference.showMenuBar) private var showMenuBar = true

    var body: some View {
        Form {
            Toggle("Show open ticket count on the Dock icon", isOn: $showDockBadge)
                .onChange(of: showDockBadge) { model?.refreshBadge() }
            Toggle("Show the menu bar item", isOn: $showMenuBar)
        }
        .formStyle(.grouped)
        .frame(width: 420)
        .padding()
    }
}
