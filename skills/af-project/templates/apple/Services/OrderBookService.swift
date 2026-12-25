import Foundation

final class OrderBookService: OrderBookServiceProtocol {
    private let httpClient: HttpClientProtocol
    private let config: ConfigProtocol

    init(httpClient: HttpClientProtocol = URLSessionHttpClient(), config: ConfigProtocol = Config()) {
        self.httpClient = httpClient
        self.config = config
    }

    func requestOrderBook(request: OrderBookRequest) async throws -> BaseResponse<OrderBookResponse> {
        try await httpClient.request(
            config.baseURL + "/api/screener/bid-offer",
            method: .get,
            queryParams: request.asDictionary()
        )
    }

    func requestOrderBook(code: String) async throws -> BaseResponse<OrderBookDetailData> {
        // Percent-encode the path segment so `/`, `?` or `..` cannot change the target endpoint.
        var allowed = CharacterSet.urlPathAllowed
        allowed.remove(charactersIn: "/")
        guard let encodedCode = code.addingPercentEncoding(withAllowedCharacters: allowed) else {
            throw AppNetworkError.invalidURL(code)
        }
        return try await httpClient.request(
            config.baseURL + "/api/stocks/orderbook/\(encodedCode)",
            method: .get
        )
    }
}
