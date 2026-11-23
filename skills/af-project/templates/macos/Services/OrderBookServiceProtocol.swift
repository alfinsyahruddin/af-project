import Foundation

public protocol OrderBookServiceProtocol {
    func requestOrderBook(request: OrderBookRequest) async throws -> BaseResponse<OrderBookResponse>
    func requestOrderBook(code: String) async throws -> BaseResponse<OrderBookDetailData>
}
