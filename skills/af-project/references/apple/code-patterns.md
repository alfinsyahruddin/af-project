# Apple Architecture & Code Patterns

Layer responsibilities, MV conventions, platform code, SwiftData rules and inviolable code patterns for iOS and macOS apps.

---

## 1. Architectural Layers & Separation of Concerns

```text
┌────────────────────────────────────────────────────────────────────────┐
│ Pages/ & Components/ (SwiftUI Views)                                   │
│ ├─ Hold view state (MV), call services, show the result                │
│ ├─ TabView (iOS) / NavigationSplitView (macOS), Liquid Glass           │
│ └─ No business formulas and no URLSession                              │
└──────────────────────────────────┬─────────────────────────────────────┘
                                   │
         ┌─────────────────────────┼─────────────────────────┐
         ▼                         ▼                         ▼
┌──────────────────┐     ┌──────────────────┐      ┌──────────────────┐
│ Services/        │     │ Helpers/         │      │ Entities/        │
│ ├─ API calls     │     │ ├─ Math engines  │      │ ├─ SwiftData     │
│ └─ Classes/      │     │ ├─ Formatters    │      │ │  @Model final  │
│    HttpClient    │     │ └─ Validation    │      │ └─ DTO structs   │
└──────────────────┘     └──────────────────┘      └──────────────────┘
```

### Layer Responsibilities Matrix

| Layer | Permitted References | Forbidden References | Primary Role |
| :--- | :--- | :--- | :--- |
| **`Entities/`** | Foundation, SwiftData | Views, network clients | SwiftData `@Model` classes and all data, DTO, request and response structs |
| **`Enums/`** | Foundation, SwiftUI value types | Views, network clients | All states, options, errors (`AppNetworkError`), methods (`HttpMethod`) and routes |
| **`Extensions/`** | Whatever the extended type needs | Network calls | Every extension of another type, including `View` modifiers and platform wrappers |
| **`Helpers/`** | Foundation | Views, database writes | Pure calculations, formatting (`FormatHelpers`), validation, comparators |
| **`Classes/`** | Foundation, Observation, `Entities/`, `Enums/` | Views | Infrastructure: `HttpClient/`, `Config/`, `GlobalState/`, `LocalStorage/`, `Toast/`, `Logger/`, `AppCommandCenter/` |
| **`Services/`** | `Classes/`, `Entities/`, `Enums/` | View state, UI | Domain API calls, one protocol and one class (or struct) each |
| **`Components/`** | SwiftUI, `Helpers/`, `Entities/`, `Enums/`, `Classes/` state | Network calls | Reusable views, view modifiers and menu commands (no `View` suffix) |
| **`Pages/`** | Everything above, SwiftData | Heavy synchronous work on the main actor | Screens (`...Page`, `...Sheet`, `...Tray`) and their `Components/` |

The one upward reference: `URLSessionHttpClient` calls `TokenService` to refresh an expired token.

---

## 2. MV Without Dependency Injection

- A view holds its state (`@State`) and calls a service or `@Query`. There are no view models, use cases or repositories. Logic worth testing goes into `Helpers/`.
- A view, service or class declares what it uses as a property or parameter **typed by its protocol, with a default value**. Tests pass mocks to services and the HTTP client.

```swift
struct ProfilePage: View {
    private let userService: UserServiceProtocol = UserService()
    private let globalState: GlobalStateProtocol = GlobalState.shared
}

final class UserService: UserServiceProtocol {
    init(httpClient: HttpClientProtocol = URLSessionHttpClient(), config: ConfigProtocol = Config()) { ... }
}
```

- Only app-wide observable state is a `shared` instance: `GlobalState`, `Toast`, `AppCommandCenter`.
- `LocalStorage` keys and saved types are a contract: changing one loses what users saved. Test them.
- `LocalStorage` is `UserDefaults`, which is not encrypted, and the starter HTTP client keeps its tokens there. If the app needs stronger protection, implement `LocalStorageProtocol` with the Keychain for those keys.

---

## 3. Navigation

- Routes are `Hashable` enums in `Enums/` (`HomeRoute`, `AuthRoute`), pushed with `NavigationStack(path:)`, `NavigationLink(value:)` and `dismiss()`. There is no router object.
- The top level is a `TabView` on iOS and a `NavigationSplitView` sidebar on macOS, both driven by `MainTab`.
- Signing in or out only changes `GlobalState.isAlreadyLogin`; `ContentPage` follows it.
- Menu commands travel through `AppCommandCenter`; only the page on screen handles them (`.onAppCommand`).

---

## 4. Platform Code

- Split with `#if os(macOS)` and `#if os(iOS)`. Never `targetEnvironment(macCatalyst)`.
- A modifier that exists on one platform only is wrapped in `Extensions/`, so pages call one name everywhere (`numberPadKeyboard()`).
- A small difference stays inline; when a whole body differs, give each platform its own property (`private var navigation: some View`). A platform-only view is its own file, wrapped in `#if os(...)`.
- UIKit and AppKit imports sit inside the matching `#if`.

---

## 5. Inviolable Rules: Do's & Don'ts

| Area | Strictly Required (DO) | Invariant Violation (DON'T) |
| :--- | :--- | :--- |
| **File Structure** | One struct, class, enum or protocol per file. | **Never** declare several domain types in one file. |
| **Structs & Enums** | All data and DTO structs in `Entities/`, all enums in `Enums/`. | **Never** declare them inline in services, helpers or views. |
| **Extensions** | Extensions of other types in `Extensions/Extension+<Type>[+<Name>].swift`. A type's own private extensions and protocol default values stay in its file. | **Never** scatter `View` or `String` extensions through pages. |
| **Concurrency** | Rely on default `MainActor` isolation; use `@concurrent` for heavy work; mark every server response type `nonisolated` ([Foundations](foundations.md#3-concurrency)). | **Never** add `@unchecked Sendable` to silence the compiler. |
| **HTTP** | Transport in `Classes/HttpClient/`, API calls in `Services/`. | **Never** call `URLSession` in views or helpers. |
| **Secrets** | Send the access token to your own API only. | **Never** log headers, queries or bodies. |
| **Error Handling** | Typed errors, `guard let` / `if let`. | **Never** use `!` or `as!` in production paths. |
| **SwiftData** | `@Model` classes are `final class`; keep `#Predicate` simple. | **Never** use nested methods or `isEmpty == false` inside `#Predicate`. |
| **View Naming** | `Page`, `Sheet`, `Tray`; components named for what they are (`TradesTable`). | **Never** suffix your own views with `View`. |
| **Precision** | `Double` for prices and fees, integers for quantities, formatted with `FormatHelpers`. | **Never** show raw floating-point numbers without `.monospacedDigit()` and formatting. |
| **Testing** | Swift Testing. | **Never** write new `XCTest` suites. |
| **Commit Style** | Descriptive natural language. | **Never** use `feat:`, `fix:`, `chore:` prefixes. |

---

## 6. SwiftData Persistence & Model Invariants

All persistence entities must reside under `Entities/` and are `final class`. Models carry no `profileId` by default:

```swift
import Foundation
import SwiftData

@Model
final class TradeEntry {
    var id: UUID
    var stockCode: String
    var buyPrice: Double
    var sellPrice: Double?
    var lots: Int
    var date: Date
    var statusRaw: String

    var status: TradeStatus {
        get { TradeStatus(rawValue: statusRaw) ?? .open }
        set { statusRaw = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        stockCode: String,
        buyPrice: Double,
        sellPrice: Double? = nil,
        lots: Int,
        date: Date = Date(),
        status: TradeStatus = .open
    ) {
        self.id = id
        self.stockCode = stockCode.uppercased()
        self.buyPrice = buyPrice
        self.sellPrice = sellPrice
        self.lots = lots
        self.date = date
        self.statusRaw = status.rawValue
    }
}
```

### Multi-Profile Partitioning (Opt-In)

Only when the user confirms the app needs multiple profiles: add `var profileId: UUID` to each profile-owned model (and its `init`), filter every query on it, and cascade-delete those records when the profile is deleted.

### Safe SwiftData `#Predicate` Rules

SwiftData predicates are translated into CoreData/SQLite SQL queries. Keep expressions simple:

```swift
// ✅ CORRECT: capture values (including enum raw values) outside the macro;
// never hardcode raw-value literals ("OPEN" vs "open" silently matches nothing)
let targetStockCode = "BBCA"
let openRaw = TradeStatus.open.rawValue
let openPredicate = #Predicate<TradeEntry> { trade in
    trade.stockCode == targetStockCode && trade.statusRaw == openRaw
}

// ❌ INCORRECT: Causes SwiftData predicate compiler crash or runtime crash
// trade.status == .open          (computed property)
// trade.statusRaw == "open"      (hardcoded literal; TradeStatus.open.rawValue is "OPEN")
// trade.stockCode.isEmpty == false (use !trade.stockCode.isEmpty)
// trade.tags.contains(where: ...) (unsupported nested closure)
```

---

## 7. Pure Calculation Helpers

Place math and metric calculations in pure Swift helpers under `Helpers/`. They must be stateless, deterministic, and easily verifiable with Swift Testing:

```swift
import Foundation

enum TradeCalculationHelpers {
    /// Computes net realized gain in currency units
    static func netRealizedGain(
        buyPrice: Double,
        sellPrice: Double,
        lots: Int,
        buyFeeRate: Double,
        sellFeeRate: Double,
        multiplier: Int = 100
    ) -> Double {
        let shares = Double(lots * multiplier)
        let grossBuy = buyPrice * shares
        let grossSell = sellPrice * shares
        let buyFee = grossBuy * buyFeeRate
        let sellFee = grossSell * sellFeeRate
        return (grossSell - sellFee) - (grossBuy + buyFee)
    }

    /// Computes win rate percentage (0.0 to 100.0)
    static func winRate(winningTrades: Int, totalClosedTrades: Int) -> Double {
        guard totalClosedTrades > 0 else { return 0.0 }
        return (Double(winningTrades) / Double(totalClosedTrades)) * 100.0
    }
}
```

---

## 8. Tests

`<AppName>Tests/` mirrors what is covered, one `<Subject>Tests.swift` suite per file: `Features/`, `Services/`, `Entities/` (decoding server payloads), `Helpers/`, `Classes/` (HTTP client, storage, app state) and `Mocks/`. Tests make no external requests: inject `MockHttpClient` into services, and stub `URLSession` with `StubURLProtocol` to test the client.
