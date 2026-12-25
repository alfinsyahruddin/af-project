import Foundation
import Testing
@testable import <AppName>

@Suite("Example service")
struct ExampleServiceTests {
    @Test("Decodes the backend BaseResponse envelope")
    func successfulDecoding() async throws {
        let json = Data(#"""
        {
            "data": "server_online",
            "status": 200,
            "message": null,
            "timestamp": "2026-12-07T04:01:00.123456789Z"
        }
        """#.utf8)
        let service = ExampleService(client: MockHttpClient(responseData: json), config: MockConfig())

        let response = try await service.requestStatus()

        #expect(response.status == 200)
        #expect(response.data == "server_online")
        #expect(response.message == nil)
    }

    @Test("Throws httpError when the status code is 404")
    func httpErrorStatus() async throws {
        let mock = MockHttpClient(responseData: Data("Not Found".utf8), statusCode: 404)
        let service = ExampleService(client: mock, config: MockConfig())

        let error = await #expect(throws: AppNetworkError.self) {
            _ = try await service.requestStatus()
        }

        #expect(error?.statusCode == 404)
    }
}
