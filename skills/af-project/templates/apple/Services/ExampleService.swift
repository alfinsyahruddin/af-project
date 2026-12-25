/// Template domain service: dependencies are protocol-typed parameters with defaults.
final class ExampleService: ExampleServiceProtocol {
    private let client: HttpClientProtocol
    private let config: ConfigProtocol

    init(client: HttpClientProtocol = URLSessionHttpClient(), config: ConfigProtocol = Config()) {
        self.client = client
        self.config = config
    }

    func requestStatus() async throws -> BaseResponse<String> {
        try await client.request(
            config.baseURL + "/api/status",
            method: .get
        )
    }
}
