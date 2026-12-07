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

## 2. Starter Files (Source of Truth)

The starter files are authoritative; copy them instead of retyping code from this guide so the guide cannot drift from compiled code.

| Concern | Starter file | Key decisions |
| :--- | :--- | :--- |
| HTTP methods | [`Enums/HttpMethod.swift`](../../templates/macos/Enums/HttpMethod.swift) | `String` raw values, `Sendable` |
| Network errors | [`Enums/AppNetworkError.swift`](../../templates/macos/Enums/AppNetworkError.swift) | Typed `invalidURL`, `invalidResponse`, `httpError`, `decodingError`, `transportError` |
| Transport contract | [`Classes/HttpClient/HttpClientProtocol.swift`](../../templates/macos/Classes/HttpClient/HttpClientProtocol.swift) | `Sendable` protocol; `request(...)` extension supplies defaults |
| Production client | [`Classes/HttpClient/URLSessionHttpClient.swift`](../../templates/macos/Classes/HttpClient/URLSessionHttpClient.swift) | ISO-8601 dates, deterministic query order, status validation, cancellation rethrown as `CancellationError` |
| Configuration | [`Classes/Config/ConfigProtocol.swift`](../../templates/macos/Classes/Config/ConfigProtocol.swift) | `Sendable` base URL provider |
| Envelope | [`Entities/BaseResponse.swift`](../../templates/macos/Entities/BaseResponse.swift) | Mirrors the backend envelope: `data`, `status`, `message?`, `timestamp`; payload is `Codable & Sendable` |
| Multipart body | [`Entities/FormData.swift`](../../templates/macos/Entities/FormData.swift) | Fields and files encoded with a per-request boundary |
| Domain service | [`Services/OrderBookService.swift`](../../templates/macos/Services/OrderBookService.swift) + [`OrderBookServiceProtocol.swift`](../../templates/macos/Services/OrderBookServiceProtocol.swift) | `final class` + `Sendable` protocol; path segments percent-encoded |
| Minimal service | [`Services/ExampleService.swift`](../../templates/macos/Services/ExampleService.swift) | Default `URLSessionHttpClient` injection |
| Tests | [`Tests/HttpClientTests.swift`](../../templates/macos/Tests/HttpClientTests.swift) | Immutable `struct MockHttpClient` (Swift 6 `Sendable`-safe), Swift Testing |

---

## 3. Service Rules

1. **Services are `final class ... : Sendable`** and their protocols refine `Sendable`, so they can be held by `@MainActor` views and called from tasks without Swift 6 sending diagnostics.
2. **Never interpolate raw input into a URL path.** Percent-encode each dynamic segment (excluding `/`) before concatenation, or throw `AppNetworkError.invalidURL`.
3. **Cancellation is not an error to show.** `URLSessionHttpClient` rethrows `CancellationError`; views should ignore it rather than presenting an alert or toast.
4. **One envelope per API.** `BaseResponse<T>` matches the af-project backend. A third-party API with a different shape gets its own envelope type in `Entities/`.
5. **Inject configured decoders.** `URLSessionHttpClient(decoder:)` uses an injected decoder as-is; configure date strategies before injecting.

---

## 4. Testing Network Services

Inject an immutable mock conforming to `HttpClientProtocol` (see [`Tests/HttpClientTests.swift`](../../templates/macos/Tests/HttpClientTests.swift)). Because the protocol refines `Sendable`, mocks are `struct`s with `let` properties configured through `init`; a `final class` with `var` state does not compile in Swift 6 mode.

```swift
let json = Data(#"{"data":"server_online","status":200,"message":null,"timestamp":"2026-12-07T04:01:00Z"}"#.utf8)
let service = ExampleService(client: MockHttpClient(responseData: json), config: TestConfig())
let response = try await service.requestStatus()
#expect(response.status == 200)
```
