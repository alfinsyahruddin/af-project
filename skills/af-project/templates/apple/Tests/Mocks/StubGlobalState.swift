@testable import <AppName>

final class StubGlobalState: GlobalStateProtocol {
    var isAlreadyLogin = true
    private(set) var theme = ThemeMode.system

    func setTheme(_ theme: ThemeMode) {
        self.theme = theme
    }
}
