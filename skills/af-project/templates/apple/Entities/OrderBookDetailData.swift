import Foundation

nonisolated struct OrderBookDetailData: Codable, Identifiable {
    var id: String { code }
    let code: String
    let bidPrice: Double
    let offerPrice: Double
    let bidVolume: Int
    let offerVolume: Int

    init(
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
