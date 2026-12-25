import SwiftUI

/// The menu bar on Mac, and keyboard shortcuts on iPad.
struct AppMenuCommands: Commands {
    private let commands = AppCommandCenter.shared

    var body: some Commands {
        // There is one window
        CommandGroup(replacing: .newItem) {}

        CommandGroup(after: .appInfo) {
            Button("Account…") { commands.send(.showAccount) }
        }

        CommandGroup(before: .toolbar) {
            ForEach(MainTab.allCases) { tab in
                Button(tab.title) { commands.send(.showTab(tab)) }
                    .keyboardShortcut(tab.shortcut, modifiers: .command)
            }

            Divider()

            Button("Refresh") { commands.send(.refresh) }
                .keyboardShortcut("r", modifiers: .command)

            Divider()
        }
    }
}
