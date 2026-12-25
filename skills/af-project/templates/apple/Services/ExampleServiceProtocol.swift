protocol ExampleServiceProtocol {
    func requestStatus() async throws -> BaseResponse<String>
}
