struct TokenService: TokenServiceProtocol {
    private let httpClient: HttpClientProtocol
    private let config: ConfigProtocol

    init(httpClient: HttpClientProtocol = URLSessionHttpClient(), config: ConfigProtocol = Config()) {
        self.httpClient = httpClient
        self.config = config
    }

    func refreshToken(refreshToken: String) async throws -> BaseResponse<Token> {
        try await httpClient.request(
            config.baseURL + "/api/users/refresh",
            method: .post,
            body: ["refresh_token": refreshToken]
        )
    }
}
