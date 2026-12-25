# Apple Networking & API Services

This guide defines the networking architecture for Apple-native iOS and macOS apps under the `af-project` standard.

> [!IMPORTANT]
> **HTTP Library & Services Location Invariant**:
> The foundational HTTP networking library (`HttpClientProtocol` and `URLSessionHttpClient`) **must strictly reside in `Classes/HttpClient/`**.
> Reusable infrastructure protocols (e.g. `ConfigProtocol`) reside in `Classes/`.
> Domain-specific API services (e.g. `OrderBookService`, `ExampleService`) **reside in `Services/`** and consume `HttpClientProtocol` and `ConfigProtocol` via dependency injection.
> Never make ad-hoc network calls (`URLSession.shared.data(...)`) directly within SwiftUI views or helpers.

---

## 1. Network Architecture Overview

The networking layer is protocol-oriented, async/await native, and runs under Swift 6 with default `MainActor` isolation:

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

## 2. Starter Files (Source of Truth)

The starter files are authoritative; copy them instead of retyping code from this guide so the guide cannot drift from compiled code.

| Concern | Starter file | Key decisions |
| :--- | :--- | :--- |
| HTTP methods | [`Enums/HttpMethod.swift`](../../templates/apple/Enums/HttpMethod.swift) | `String` raw values |
| Network errors | [`Enums/AppNetworkError.swift`](../../templates/apple/Enums/AppNetworkError.swift) | Typed cases; `httpError` shows the envelope's `message` |
| Response types | [`Entities/BaseResponse.swift`](../../templates/apple/Entities/BaseResponse.swift) | `nonisolated`, as are all payload types |
| Transport contract | [`Classes/HttpClient/HttpClientProtocol.swift`](../../templates/apple/Classes/HttpClient/HttpClientProtocol.swift) | `request(...)` extension supplies defaults |
| Production client | [`Classes/HttpClient/URLSessionHttpClient.swift`](../../templates/apple/Classes/HttpClient/URLSessionHttpClient.swift) | Token, refresh, retry, ISO-8601 dates, cancellation rethrown as `CancellationError` |
| Shared refresh | [`Classes/HttpClient/TokenRefresher.swift`](../../templates/apple/Classes/HttpClient/TokenRefresher.swift) | One refresh at a time |
| Logging | [`Classes/HttpClient/HttpLogger.swift`](../../templates/apple/Classes/HttpClient/HttpLogger.swift) | Method, host, path and status only |
| Configuration | [`Classes/Config/`](../../templates/apple/Classes/Config/) | `BASE_URL` from `Info.plist` |
| Envelope | [`Entities/BaseResponse.swift`](../../templates/apple/Entities/BaseResponse.swift) | `data`, `status`, `message?`, `timestamp`; use `BaseResponse<Nil>` when there is no data |
| Multipart body | [`Entities/FormData.swift`](../../templates/apple/Entities/FormData.swift) | Per-request boundary |
| Token refresh call | [`Services/TokenService.swift`](../../templates/apple/Services/TokenService.swift) | `POST /api/users/refresh` |
| Domain service | [`Services/OrderBookService.swift`](../../templates/apple/Services/OrderBookService.swift) | Path segments percent-encoded |
| Minimal service | [`Services/ExampleService.swift`](../../templates/apple/Services/ExampleService.swift) | Default-value dependencies |
| Tests | [`Tests/`](../../templates/apple/Tests/) | `MockHttpClient` for services; `StubURLProtocol` for the client |

---

## 3. Client Behaviour & Service Rules

1. **Token:** sent only to URLs on `config.baseURL`'s scheme, host and port. A third-party call never carries it.
2. **401:** refresh once and retry. Requests that fail together share one refresh. If the server still refuses, `GlobalState.isAlreadyLogin` becomes `false`, which removes both tokens.
3. **408:** retried up to 3 times, 1 second apart. Other statuses are not retried.
4. **Cancellation is not an error to show.** The client rethrows `CancellationError`, and `Toast` ignores it.
5. **Services are `final class` or `struct`**, each with a protocol, with dependencies as default-value parameters.
6. **Never interpolate raw input into a URL path.** Percent-encode each dynamic segment (excluding `/`), or throw `AppNetworkError.invalidURL`.
7. **One envelope per API.** `BaseResponse<T>` matches the af-project backend. A third-party API with another shape gets its own type in `Entities/`.
8. **Inject configured decoders.** `URLSessionHttpClient(decoder:)` uses an injected decoder as-is.
9. **Decoding leaves the main actor:** the client parses responses in a `@concurrent` function, so every type in a server response is `nonisolated` and `Sendable` ([Concurrency](foundations.md#3-concurrency)). If a property wrapper prevents that on a type, mark only its conformance (`struct Price: nonisolated Codable`).

---

## 4. Testing Network Services

Give a service `MockHttpClient` (see [`Tests/Services/ExampleServiceTests.swift`](../../templates/apple/Tests/Services/ExampleServiceTests.swift)):

```swift
let json = Data(#"{"data":"server_online","status":200,"message":null,"timestamp":"2026-12-07T04:01:00Z"}"#.utf8)
let service = ExampleService(client: MockHttpClient(responseData: json), config: MockConfig())
let response = try await service.requestStatus()
#expect(response.status == 200)
```

Test the client itself with `StubURLProtocol`, in-memory storage and a stub global state (see [`Tests/Classes/HttpClientTests.swift`](../../templates/apple/Tests/Classes/HttpClientTests.swift)). That suite is `.serialized`, because the stub has one handler.
