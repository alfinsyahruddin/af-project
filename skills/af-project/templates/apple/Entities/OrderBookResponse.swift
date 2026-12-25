import Foundation

nonisolated struct OrderBookResponse: Codable {
    let items: [OrderBookDetailData]

    init(items: [OrderBookDetailData] = []) {
        self.items = items
    }
}
