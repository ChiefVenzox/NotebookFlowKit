import SwiftUI

@main
struct NotebookFlowDemoApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        #if os(macOS)
        .defaultSize(width: 980, height: 700)
        #endif
    }
}
