import Testing
import Foundation
@testable import <AppName>

/// Immutable mock: `HttpClientProtocol` refines `Sendable`, so mocks are value types.
nonisolated struct MockHttpClient: HttpClientProtocol {
    let responseData: Data
    let statusCode: Int

    init(responseData: Data = Data(), statusCode: Int = 200) {
        self.responseData = responseData
        self.statusCode = statusCode
    }

    func _request<T: Codable>(
        _ url: String,
        method: HttpMethod,
        queryParams: [String: Any]?,
        body: [String: Any]?,
        formData: FormData?,
        type: T.Type
    ) async throws -> T {
        guard (200...299).contains(statusCode) else {
            throw AppNetworkError.httpError(statusCode: statusCode, data: responseData)
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(T.self, from: responseData)
    }
}

nonisolated private struct TestConfig: ConfigProtocol {
    var baseURL: String = "https://api.example.com"
}

@Suite("HttpClient Protocol & Mock Tests")
nonisolated struct HttpClientTests {
    @Test("Mock client decodes the backend BaseResponse envelope")
    func successfulDecoding() async throws {
        let json = Data(#"""
        {
            "data": "server_online",
            "status": 200,
            "message": null,
            "timestamp": "2026-12-07T04:01:00.123456789Z"
        }
        """#.utf8)
        let service = ExampleService(client: MockHttpClient(responseData: json), config: TestConfig())

        let response = try await service.requestStatus()

        #expect(response.status == 200)
        #expect(response.data == "server_online")
        #expect(response.message == nil)
    }

    @Test("Mock client throws httpError when status code is 404")
    func httpErrorStatus() async throws {
        let mock = MockHttpClient(responseData: Data("Not Found".utf8), statusCode: 404)
        let service = ExampleService(client: mock, config: TestConfig())

        await #expect(throws: AppNetworkError.self) {
            let _: BaseResponse<String> = try await service.requestStatus()
        }
    }
}
