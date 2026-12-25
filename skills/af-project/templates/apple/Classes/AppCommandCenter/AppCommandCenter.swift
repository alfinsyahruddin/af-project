import Observation

/// Carries menu bar commands to the page on screen.
@Observable
final class AppCommandCenter {
    static let shared = AppCommandCenter()

    private(set) var request: AppCommandRequest?

    func send(_ command: AppCommand) {
        request = AppCommandRequest(command: command)
    }
}
