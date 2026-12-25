/// App-wide state, such as the login status and the theme.
protocol GlobalStateProtocol: AnyObject {
    var isAlreadyLogin: Bool { get set }
    var theme: ThemeMode { get }
    func setTheme(_ theme: ThemeMode)
}
