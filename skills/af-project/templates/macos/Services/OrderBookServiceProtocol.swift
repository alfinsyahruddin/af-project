import Foundation

nonisolated public protocol OrderBookServiceProtocol: Sendable {
    func requestOrderBook(request: OrderBookRequest) async throws -> BaseResponse<OrderBookResponse>
    func requestOrderBook(code: String) async throws -> BaseResponse<OrderBookDetailData>
}
