# macOS Networking & API Services

This guide defines the networking architecture for Apple-native macOS applications under the `af-project` standard.

> [!IMPORTANT]
> **HTTP Library & Services Location Invariant**:
> The foundational HTTP networking library (`HttpClientProtocol` and `URLSessionHttpClient`) **must strictly reside in `Classes/HttpClient/`**.
> Reusable infrastructure protocols (e.g. `ConfigProtocol`) reside in `Classes/`.
> Domain-specific API services (e.g. `OrderBookService`, `ExampleService`) **reside in `Services/`** and consume `HttpClientProtocol` and `ConfigProtocol` via dependency injection.
> Never make ad-hoc network calls (`URLSession.shared.data(...)`) directly within SwiftUI views or helpers.

---

## 1. Network Architecture Overview

The networking layer is protocol-oriented, async/await native, and strictly conforms to Swift 6 concurrency (`Sendable`):

```mermaid
flowchart LR
    Views["SwiftUI Views (Pages/)"] --> DomainService["Domain Service (Services/)"]
    DomainService --> Protocol["HttpClientProtocol (Classes/HttpClient/)"]
    DomainService --> Config["ConfigProtocol (Classes/Config/)"]
    Protocol --> ProductionClient["URLSessionHttpClient (Classes/HttpClient/)"]
    Protocol -.-> MockClient["MockHttpClient (Tests/)"]
    ProductionClient --> URLSession["Apple URLSession Engine"]
```

### Layer Rules
1. **Library & Service Separation**: Reusable HTTP client primitives live in `Classes/HttpClient/`. Business domain endpoints and API workflows live in `Services/`.
2. **Protocol Decoupling**: All domain services depend on `HttpClientProtocol` and `ConfigProtocol`, not concrete runtime singletons.
3. **Strict Struct & Enum Placement**:
   - ALL request/response structs, payloads, and DTOs reside in **`Entities/`** (e.g. `FormData.swift`, `BaseResponse.swift`, `OrderBookRequest.swift`, `OrderBookResponse.swift`).
   - ALL enumerations reside in **`Enums/`** (e.g. `HttpMethod.swift`, `AppNetworkError.swift`).
   - `Services/` contains only domain service protocols and service classes.
4. **Mockability**: Unit test suites inject mock implementations of `HttpClientProtocol` without triggering live network egress.

---

## 2. HTTP Method Enumeration (`Enums/HttpMethod.swift`)

```swift
import Foundation

// HTTP methods defined in RFC 7231 §4.3
public enum HttpMethod: String, Sendable {
    case connect = "CONNECT"
    case delete = "DELETE"
    case get = "GET"
    case head = "HEAD"
    case options = "OPTIONS"
    case patch = "PATCH"
    case post = "POST"
    case put = "PUT"
    case query = "QUERY"
    case trace = "TRACE"
}
```

---

## 3. Core Protocol & Extension: `HttpClientProtocol` (`Classes/HttpClient/HttpClientProtocol.swift`)

The protocol defines the async contract for executing HTTP requests with convenient default parameter extensions:

```swift
import Foundation

public protocol HttpClientProtocol: Sendable {
    func _request<T: Codable>(
        _ url: String,
        method: HttpMethod,
        queryParams: [String: Any]?,
        body: [String: Any]?,
        formData: FormData?,
        type: T.Type
    ) async throws -> T
}

// Provide Default Value
public extension HttpClientProtocol {
    func request<T: Codable>(
        _ url: String,
        method: HttpMethod = .get,
        queryParams: [String: Any]? = nil,
        body: [String: Any]? = nil,
        formData: FormData? = nil
    ) async throws -> T {
        return try await _request(
            url,
            method: method,
            queryParams: queryParams,
            body: body,
            formData: formData,
            type: T.self
        )
    }
}
```

---

## 4. Production Client: `URLSessionHttpClient` (`Classes/HttpClient/URLSessionHttpClient.swift`)

The concrete `URLSession` implementation handles query parameter encoding, multipart/form-data, JSON serialization, status code validation, and response decoding:

```swift
import Foundation

/// Production URLSession-based implementation of HttpClientProtocol
public final class URLSessionHttpClient: HttpClientProtocol {
    private let session: URLSession
    private let decoder: JSONDecoder

    public init(
        session: URLSession = .shared,
        decoder: JSONDecoder = JSONDecoder()
    ) {
        self.session = session
        self.decoder = decoder
        self.decoder.dateDecodingStrategy = .iso8601
    }

    public func _request<T: Codable>(
        _ url: String,
        method: HttpMethod,
        queryParams: [String: Any]?,
        body: [String: Any]?,
        formData: FormData?,
        type: T.Type
    ) async throws -> T {
        guard var components = URLComponents(string: url) else {
            throw AppNetworkError.invalidURL(url)
        }

        if let queryParams = queryParams, !queryParams.isEmpty {
            var items = components.queryItems ?? []
            for (key, value) in queryParams {
                items.append(URLQueryItem(name: key, value: "\(value)"))
            }
            components.queryItems = items
        }

        guard let targetURL = components.url else {
            throw AppNetworkError.invalidURL(url)
        }

        var request = URLRequest(url: targetURL)
        request.httpMethod = method.rawValue
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        if let formData = formData {
            let boundary = "Boundary-\(UUID().uuidString)"
            request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
            request.httpBody = formData.encode(boundary: boundary)
        } else if let body = body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        }

        do {
            let (data, rawResponse) = try await session.data(for: request)
            guard let httpResponse = rawResponse as? HTTPURLResponse else {
                throw AppNetworkError.invalidResponse
            }

            guard (200...299).contains(httpResponse.statusCode) else {
                throw AppNetworkError.httpError(statusCode: httpResponse.statusCode, data: data)
            }

            return try decoder.decode(T.self, from: data)
        } catch let error as AppNetworkError {
            throw error
        } catch let error as DecodingError {
            throw AppNetworkError.decodingError(error)
        } catch {
            throw AppNetworkError.transportError(error)
        }
    }
}
```

---

## 5. Network Entities (`Entities/`)

### `Entities/FormData.swift`
```swift
import Foundation

public struct FormData: Sendable {
    public var fields: [String: String]
    public var files: [String: Data]

    public init(fields: [String: String] = [:], files: [String: Data] = [:]) {
        self.fields = fields
        self.files = files
    }

    public func encode(boundary: String) -> Data {
        var body = Data()
        for (key, value) in fields {
            if let boundaryData = "--\(boundary)\r\n".data(using: .utf8),
               let disposition = "Content-Disposition: form-data; name=\"\(key)\"\r\n\r\n".data(using: .utf8),
               let valData = "\(value)\r\n".data(using: .utf8) {
                body.append(boundaryData)
                body.append(disposition)
                body.append(valData)
            }
        }
        for (key, data) in files {
            if let boundaryData = "--\(boundary)\r\n".data(using: .utf8),
               let disposition = "Content-Disposition: form-data; name=\"\(key)\"; filename=\"\(key)\"\r\n".data(using: .utf8),
               let contentType = "Content-Type: application/octet-stream\r\n\r\n".data(using: .utf8),
               let newline = "\r\n".data(using: .utf8) {
                body.append(boundaryData)
                body.append(disposition)
                body.append(contentType)
                body.append(data)
                body.append(newline)
            }
        }
        if let closing = "--\(boundary)--\r\n".data(using: .utf8) {
            body.append(closing)
        }
        return body
    }
}
```

### `Entities/BaseResponse.swift`
```swift
import Foundation

public struct BaseResponse<T: Codable>: Codable, Sendable {
    public let code: Int
    public let message: String
    public let data: T?

    public init(code: Int = 200, message: String = "Success", data: T? = nil) {
        self.code = code
        self.message = message
        self.data = data
    }
}
```

---

## 6. Service Implementation Example (`Services/`)

### `Classes/Config/ConfigProtocol.swift`
```swift
import Foundation

public protocol ConfigProtocol: Sendable {
    var baseURL: String { get }
}
```

### `Services/OrderBookServiceProtocol.swift`
```swift
import Foundation

public protocol OrderBookServiceProtocol {
    func requestOrderBook(request: OrderBookRequest) async throws -> BaseResponse<OrderBookResponse>
    func requestOrderBook(code: String) async throws -> BaseResponse<OrderBookDetailData>
}
```

### `Services/OrderBookService.swift`
```swift
import Foundation

public class OrderBookService: OrderBookServiceProtocol {
    private let httpClient: HttpClientProtocol
    private let config: ConfigProtocol

    public init(httpClient: HttpClientProtocol, config: ConfigProtocol) {
        self.httpClient = httpClient
        self.config = config
    }

    public func requestOrderBook(request: OrderBookRequest) async throws -> BaseResponse<OrderBookResponse> {
        try await httpClient.request(
            config.baseURL + "/api/screener/bid-offer",
            method: .get,
            queryParams: request.asDictionary()
        )
    }

    public func requestOrderBook(code: String) async throws -> BaseResponse<OrderBookDetailData> {
        try await httpClient.request(
            config.baseURL + "/api/stocks/orderbook/\(code)",
            method: .get
        )
    }
}
```

### `Services/ExampleService.swift`
```swift
import Foundation

public final class ExampleService: Sendable {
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
```

---

## 7. Testing Network Services (`Tests/HttpClientTests.swift`)

In unit and integration tests, verify domain services using a mock conforming to `HttpClientProtocol`:

```swift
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
```
