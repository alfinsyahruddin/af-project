import Foundation
import Synchronization
@testable import <AppName>

/// Stands in for `LocalStorage`, so that tests never touch the app's saved data.
final class InMemoryLocalStorage: LocalStorageProtocol {
    private let items = Mutex<[String: Data]>([:])

    func get<T: Codable>(key: LocalStorageKey, type: T.Type) -> T? {
        guard let data = items.withLock({ $0[key.rawValue] }) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    func set<T: Codable>(key: LocalStorageKey, value: T) {
        guard let data = try? JSONEncoder().encode(value) else { return }
        items.withLock { $0[key.rawValue] = data }
    }

    func remove(key: LocalStorageKey) {
        items.withLock { $0[key.rawValue] = nil }
    }
}
