import Observation

@Observable
final class GlobalState: GlobalStateProtocol {
    static let shared = GlobalState()

    var isAlreadyLogin = false {
        didSet { loginDidChange() }
    }

    private(set) var theme = ThemeMode.system

    @ObservationIgnored private let localStorage: LocalStorageProtocol

    init(localStorage: LocalStorageProtocol = LocalStorage()) {
        self.localStorage = localStorage

        theme = localStorage.get(key: .theme, type: ThemeMode.self) ?? .system
        isAlreadyLogin = localStorage.get(key: .isAlreadyLogin, type: Bool.self) == true
    }

    func setTheme(_ theme: ThemeMode) {
        self.theme = theme
        localStorage.set(key: .theme, value: theme)
    }

    private func loginDidChange() {
        localStorage.set(key: .isAlreadyLogin, value: isAlreadyLogin)

        if !isAlreadyLogin {
            localStorage.remove(key: .accessToken)
            localStorage.remove(key: .refreshToken)
        }
    }
}
