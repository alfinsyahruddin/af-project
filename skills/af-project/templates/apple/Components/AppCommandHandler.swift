import SwiftUI

/// Runs a menu command only on the page that is on screen.
struct AppCommandHandler: ViewModifier {
    let perform: (AppCommand) -> Void

    private let commands = AppCommandCenter.shared

    @Environment(\.receivesAppCommands) private var receivesAppCommands
    @State private var isVisible = false

    func body(content: Content) -> some View {
        content
            .onAppear { isVisible = true }
            .onDisappear { isVisible = false }
            .onChange(of: commands.request) { _, request in
                if isVisible && receivesAppCommands, let request { perform(request.command) }
            }
    }
}
