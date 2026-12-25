import Foundation
import Testing
@testable import <AppName>

/// Serialized because `StubURLProtocol` has one handler for all sessions.
@Suite("URLSession HTTP client", .serialized)
struct HttpClientTests {
    nonisolated private static let ok = #"{"status":200,"data":"ok","timestamp":"2026-12-07T04:01:00Z"}"#
    nonisolated private static let unauthorized = #"{"status":401,"message":"Unauthorized"}"#

    private let storage = InMemoryLocalStorage()
    private let globalState = StubGlobalState()
    private let client: URLSessionHttpClient

    init() {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.protocolClasses = [StubURLProtocol.self]
        client = URLSessionHttpClient(
            session: URLSession(configuration: configuration),
            localStorage: storage,
            globalState: globalState,
            config: MockConfig(),
            tokenRefresher: TokenRefresher(),
            retryDelay: .zero
        )
        storage.set(key: .accessToken, value: "old")
        storage.set(key: .refreshToken, value: "old-refresh")
    }

    private func stub(
        _ respond: @escaping @Sendable (_ path: String, _ token: String) -> (status: Int, body: String)
    ) -> RequestLog {
        let log = RequestLog()
        StubURLProtocol.handler.withLock {
            $0 = { request in
                let path = request.url?.path() ?? ""
                let token = request.value(forHTTPHeaderField: "Authorization") ?? ""
                log.append("\(path) \(token)")
                return respond(path, token)
            }
        }
        return log
    }

    private func get(_ url: String = "https://api.example.com/api/stocks") async throws -> String? {
        let response: BaseResponse<String> = try await client.request(url)
        return response.data
    }

    /// Accepts only the new token, which the refresh endpoint hands out.
    private func stubExpiredToken() -> RequestLog {
        stub { path, token in
            if path == "/api/users/refresh" {
                let body = #"{"status":200,"data":{"access_token":"new","refresh_token":"new-refresh"},"timestamp":"2026-12-07T04:01:00Z"}"#
                return (200, body)
            }
            return token == "Bearer new" ? (200, Self.ok) : (401, Self.unauthorized)
        }
    }

    @Test("Refreshes the token once and retries")
    func refreshesAndRetries() async throws {
        let log = stubExpiredToken()

        #expect(try await get() == "ok")
        #expect(log.entries == [
            "/api/stocks Bearer old",
            "/api/users/refresh Bearer old",
            "/api/stocks Bearer new",
        ])
        #expect(storage.get(key: .refreshToken, type: String.self) == "new-refresh")
        #expect(globalState.isAlreadyLogin)
    }

    @Test("Requests that fail together share one refresh")
    func sharesOneRefresh() async throws {
        let log = stubExpiredToken()

        async let first = get()
        async let second = get()
        let results = try await [first, second]

        #expect(results == ["ok", "ok"])
        #expect(log.entries.filter { $0.hasPrefix("/api/users/refresh") }.count == 1)
    }

    @Test("Signs out when the token cannot be refreshed, with the server's message")
    func signsOut() async {
        _ = stub { _, _ in (401, Self.unauthorized) }

        let error = await #expect(throws: AppNetworkError.self) {
            _ = try await get()
        }

        #expect(error?.statusCode == 401)
        #expect(error?.errorDescription == "Unauthorized")
        #expect(!globalState.isAlreadyLogin)
    }

    @Test("Retries a timed out request three times")
    func retriesTimeouts() async {
        let log = stub { _, _ in (408, "") }

        let error = await #expect(throws: AppNetworkError.self) {
            _ = try await get()
        }

        #expect(error?.statusCode == 408)
        #expect(log.entries.count == 4)
    }

    @Test("Never sends the token to another server")
    func keepsTokenPrivate() async {
        let log = stub { _, _ in (401, "") }

        _ = await #expect(throws: AppNetworkError.self) {
            _ = try await get("https://other.example.org/api/stocks")
        }

        #expect(log.entries == ["/api/stocks "])
        #expect(globalState.isAlreadyLogin)
    }
}
