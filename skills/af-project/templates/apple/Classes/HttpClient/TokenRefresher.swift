/// Runs one token refresh at a time, so requests that fail together share it.
/// A rotated refresh token can only be used once.
final class TokenRefresher {
    static let shared = TokenRefresher()

    private var running: Task<Bool, Never>?

    func refresh(using operation: @escaping () async -> Bool) async -> Bool {
        if let running {
            return await running.value
        }

        let task = Task { await operation() }
        running = task
        defer { running = nil }
        return await task.value
    }
}
