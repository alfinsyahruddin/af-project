import SwiftUI

/// Root of the app.
struct ContentPage: View {
    private let globalState: GlobalStateProtocol = GlobalState.shared

    var body: some View {
        // With sign-in, switch here between `AuthPage` and `HomePage` on `globalState.isAlreadyLogin`.
        HomePage()
            .preferredColorScheme(globalState.theme.colorScheme)
            .toastHost()
    }
}
