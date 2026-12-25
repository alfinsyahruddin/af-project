import Foundation
import Observation

/// Holds the toast on screen. `ToastHost` draws it over the page or sheet in front.
@Observable
final class Toast: ToastProtocol {
    static let shared = Toast()

    private(set) var current: ToastData?
    /// Views that can draw the toast. The last one is in front.
    private(set) var hosts: [UUID] = []

    /// A request made while a toast is on screen is dropped.
    func show(_ message: String, type: ToastType) {
        guard current == nil else { return }
        current = ToastData(message: message, type: type)
    }

    func showError(_ error: Error) {
        // Leaving a page cancels its requests, which is not a failure.
        guard !(error is CancellationError) else { return }
        show(error.localizedDescription, type: .error)
    }

    func hide() {
        current = nil
    }

    func addHost(_ id: UUID) {
        hosts.removeAll { $0 == id }
        hosts.append(id)
    }

    func removeHost(_ id: UUID) {
        hosts.removeAll { $0 == id }
    }
}
