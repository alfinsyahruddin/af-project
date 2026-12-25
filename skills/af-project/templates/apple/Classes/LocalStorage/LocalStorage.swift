import Foundation

/// JSON values in `UserDefaults`, which is not encrypted.
struct LocalStorage: LocalStorageProtocol {
    func get<T: Codable>(key: LocalStorageKey, type: T.Type) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key.rawValue) else { return nil }
        return try? JSONDecoder().decode(type, from: data)
    }

    func set<T: Codable>(key: LocalStorageKey, value: T) {
        guard let data = try? JSONEncoder().encode(value) else {
            Logger.error("Failed to save \(key.rawValue)")
            return
        }
        UserDefaults.standard.set(data, forKey: key.rawValue)
    }

    func remove(key: LocalStorageKey) {
        UserDefaults.standard.removeObject(forKey: key.rawValue)
    }
}
