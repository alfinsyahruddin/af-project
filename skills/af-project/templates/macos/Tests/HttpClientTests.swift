import Testing
import Foundation

final class MockHttpClient: HttpClientProtocol {
    var responseData: Data = Data()
    var statusCode: Int = 200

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
        return try JSONDecoder().decode(T.self, from: responseData)
    }
}

private struct TestConfig: ConfigProtocol {
    var baseURL: String = "https://api.example.com"
}

@Suite("HttpClient Protocol & Mock Tests")
struct HttpClientTests {
    @Test("Mock client successfully decodes BaseResponse payload")
    func testSuccessfulDecoding() async throws {
        let mock = MockHttpClient()
        let json = """
        {
            "code": 200,
            "message": "OK",
            "data": "server_online"
        }
        """.data(using: .utf8)!
        mock.responseData = json

        let service = ExampleService(client: mock, config: TestConfig())
        let response = try await service.requestStatus()

        #expect(response.code == 200)
        #expect(response.data == "server_online")
    }

    @Test("Mock client throws httpError when status code is 404")
    func testHttpErrorStatus() async throws {
        let mock = MockHttpClient()
        mock.statusCode = 404
        mock.responseData = "Not Found".data(using: .utf8)!

        let service = ExampleService(client: mock, config: TestConfig())

        await #expect(throws: AppNetworkError.self) {
            let _: BaseResponse<String> = try await service.requestStatus()
        }
    }
}
