import SwiftUI

/// Rename to `<AppName>App` and the file to `<AppName>App.swift`.
@main
struct MainApp: App {
    /// Unit tests only need the process. Starting the app would read saved data and call the server.
    private let isRunningTests = NSClassFromString("XCTestCase") != nil

    var body: some Scene {
        WindowGroup {
            if !isRunningTests {
                ContentPage()
                    #if os(macOS)
                    .frame(minWidth: 640, minHeight: 560)
                    #endif
            }
        }
        // Add `.modelContainer(for:)` here once the app has SwiftData models.
        #if os(macOS)
        .defaultSize(width: 1100, height: 760)
        .windowResizability(.contentMinSize)
        #endif
        .commands { AppMenuCommands() }
    }
}
