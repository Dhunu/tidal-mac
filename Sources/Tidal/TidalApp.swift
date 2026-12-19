import SwiftUI
import TidalCore

@main
struct TidalApp: App {
    @State private var model: AppModel?
    @State private var startupError: String?

    var body: some Scene {
        WindowGroup {
            Group {
                if let model {
                    ContentView(model: model)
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
                } catch {
                    startupError = "Could not open the database: \(error.localizedDescription)"
                }
            }
        }
    }
}
