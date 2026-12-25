protocol LocalStorageProtocol {
    func get<T: Codable>(key: LocalStorageKey, type: T.Type) -> T?
    func set<T: Codable>(key: LocalStorageKey, value: T)
    func remove(key: LocalStorageKey)
}
