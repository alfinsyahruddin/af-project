import Foundation

public class OrderBookService: OrderBookServiceProtocol {
    private let httpClient: HttpClientProtocol
    private let config: ConfigProtocol

    public init(httpClient: HttpClientProtocol, config: ConfigProtocol) {
        self.httpClient = httpClient
        self.config = config
    }

    public func requestOrderBook(request: OrderBookRequest) async throws -> BaseResponse<OrderBookResponse> {
        try await httpClient.request(
            config.baseURL + "/api/screener/bid-offer",
            method: .get,
            queryParams: request.asDictionary()
        )
    }

    public func requestOrderBook(code: String) async throws -> BaseResponse<OrderBookDetailData> {
        try await httpClient.request(
            config.baseURL + "/api/stocks/orderbook/\(code)",
            method: .get
        )
    }
}
