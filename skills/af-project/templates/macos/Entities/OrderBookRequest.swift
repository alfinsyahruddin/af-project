import Foundation

nonisolated public struct OrderBookRequest: Codable, Sendable {
    public let page: Int
    public let limit: Int

    public init(page: Int = 1, limit: Int = 20) {
        self.page = page
        self.limit = limit
    }

    public func asDictionary() -> [String: Any] {
        return [
            "page": page,
            "limit": limit
        ]
    }
}
