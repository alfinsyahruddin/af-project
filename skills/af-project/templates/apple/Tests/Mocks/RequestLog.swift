import Synchronization

/// What `StubURLProtocol` was asked, as `<path> <Authorization header>`.
nonisolated final class RequestLog: Sendable {
    private let items = Mutex<[String]>([])

    var entries: [String] {
        items.withLock { $0 }
    }

    func append(_ entry: String) {
        items.withLock { $0.append(entry) }
    }
}
