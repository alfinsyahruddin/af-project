protocol TokenServiceProtocol {
    func refreshToken(refreshToken: String) async throws -> BaseResponse<Token>
}
