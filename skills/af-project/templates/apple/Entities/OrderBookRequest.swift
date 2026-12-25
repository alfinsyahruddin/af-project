import Foundation

struct OrderBookRequest: Codable {
    let page: Int
    let limit: Int

    init(page: Int = 1, limit: Int = 20) {
        self.page = page
        self.limit = limit
    }

    func asDictionary() -> [String: Any] {
        return [
            "page": page,
            "limit": limit
        ]
    }
}
