import Foundation

public struct OrderBookResponse: Codable, Sendable {
    public let items: [OrderBookDetailData]

    public init(items: [OrderBookDetailData] = []) {
        self.items = items
    }
}
