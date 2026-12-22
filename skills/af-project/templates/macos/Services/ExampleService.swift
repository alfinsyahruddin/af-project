import Foundation

/// Template domain service demonstrating dependency injection with HttpClientProtocol
nonisolated public final class ExampleService: Sendable {
    private let client: HttpClientProtocol
    private let config: ConfigProtocol

    public init(client: HttpClientProtocol = URLSessionHttpClient(), config: ConfigProtocol) {
        self.client = client
        self.config = config
    }

    /// Requests remote status using HttpClientProtocol
    public func requestStatus() async throws -> BaseResponse<String> {
        return try await client.request(
            config.baseURL + "/api/status",
            method: .get
        )
    }
}
