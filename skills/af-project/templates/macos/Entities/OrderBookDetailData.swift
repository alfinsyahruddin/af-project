import Foundation

nonisolated public struct OrderBookDetailData: Codable, Sendable, Identifiable {
    public var id: String { code }
    public let code: String
    public let bidPrice: Double
    public let offerPrice: Double
    public let bidVolume: Int
    public let offerVolume: Int

    public init(
        code: String,
        bidPrice: Double,
        offerPrice: Double,
        bidVolume: Int,
        offerVolume: Int
    ) {
        self.code = code
        self.bidPrice = bidPrice
        self.offerPrice = offerPrice
        self.bidVolume = bidVolume
        self.offerVolume = offerVolume
    }
}
