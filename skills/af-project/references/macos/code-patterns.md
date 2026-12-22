# macOS Architecture & Code Patterns

This guide defines the architectural standards, layer responsibilities, SwiftData persistence rules, concurrency discipline, and inviolable code patterns for Apple-native macOS desktop applications.

---

## 1. Architectural Layers & Separation of Concerns

```text
┌────────────────────────────────────────────────────────────────────────┐
│ Pages/ & Components/ (SwiftUI Views on @MainActor)                     │
│ ├─ Declarative layouts, NavigationSplitView, Liquid Glass (macOS 26)   │
│ ├─ Interactive Tables, Apple Charts, bottom trays & sheets         │
│ └─ Zero business calculation formulas; triggers actions & reads state  │
└──────────────────────────────────┬─────────────────────────────────────┘
                                   │
         ┌─────────────────────────┼─────────────────────────┐
         ▼                         ▼                         ▼
┌──────────────────┐     ┌──────────────────┐      ┌──────────────────┐
│ Services/        │     │ Helpers/         │      │ Entities/        │
│ ├─ HttpClient    │     │ ├─ Math engines  │      │ ├─ SwiftData     │
│ ├─ API Adapters  │     │ ├─ Formatters    │      │ │  @Model final  │
│ └─ URLSession    │     │ └─ Comparators   │      │ └─ @Model        │
└──────────────────┘     └──────────────────┘      └──────────────────┘
```

### Layer Responsibilities Matrix

| Layer | Permitted References | Forbidden References | Primary Role |
| :--- | :--- | :--- | :--- |
| **`Entities/`** | Foundation, SwiftData | SwiftUI, AppKit, UI views, network clients | SwiftData `@Model` classes, domain entity structs, DTO structs, request/response structs (ALL structs belong here, one type per file) |
| **`Enums/`** | Foundation | SwiftUI views, network clients | ALL domain states, status enums, filter options, and error enums (e.g. `AppNetworkError`, `HttpMethod`) (ALL enums belong here, one type per file) |
| **`Helpers/`** | Foundation | SwiftUI view hierarchies, direct database operations | Pure calculation functions, formatting (`FormatHelpers`), table comparators |
| **`Classes/HttpClient/`** | Foundation, `Entities/`, `Enums/` | SwiftUI, direct database drivers | Reusable HTTP transport library (`HttpClientProtocol`, `URLSessionHttpClient`) |
| **`Services/`** | Foundation, `Classes/HttpClient/`, `Entities/`, `Enums/` | SwiftUI view states, UI rendering | Domain business services and API orchestrators (classes only; consumes `HttpClientProtocol` and `ConfigProtocol`) |
| **`Components/`** | SwiftUI, Foundation, `Helpers/`, `Entities/`, `Enums/` | Raw network calls, database mutation bypass | Reusable desktop controls, badges, table cells (no `View` suffix) |
| **`Pages/`** | SwiftUI, SwiftData, `Components/`, `Helpers/`, `Services/`, `Entities/`, `Enums/` | Heavy synchronous file/network I/O on `@MainActor` | Feature coordination, screen layout, user intent dispatch (`...Page`, `...Sheet`, `...Tray`) |

---

## 2. Inviolable macOS Rules: Do's & Don'ts

| Area | Strictly Required (DO) | Invariant Violation (DON'T) |
| :--- | :--- | :--- |
| **File Structure** | One type per file (one struct, class, or enum per `.swift` file). | **Never** declare multiple domain types or public models in a single file. |
| **Structs Placement** | Place ALL structs (data models, DTOs, request/response payloads) in `Entities/`. | **Never** declare data or DTO structs inline inside Services, Helpers, or Views. |
| **Enums Placement** | Place ALL enums (domain enums, status, options, error enums, HTTP methods) in `Enums/`. | **Never** place enums inside `Entities/`, `Services/`, or `Classes/`. |
| **HTTP Transport Location** | Place `HttpClientProtocol` and `URLSessionHttpClient` in `Classes/HttpClient/`; place domain API services in `Services/`. | **Never** place core HTTP client implementations inside `Services/` or call `URLSession.shared` in views. |
| **Error Handling** | Return typed throwing errors or `Result<T, AppError>`; safely unwrap with `guard let` or `if let`. | **Never** call `!` (force unwrap) or `as!` (force cast) in production paths. |
| **Thread Discipline** | Isolate UI views and view models to `@MainActor`. Offload heavy math or I/O to background tasks. | **Never** perform synchronous network calls or disk parsing on the UI thread. |
| **SwiftData Safety** | Make `@Model` classes `final class`. Add `profileId: UUID` only if the app has multiple profiles. Keep `#Predicate` simple. | **Never** use complex nested methods or `isEmpty == false` inside `#Predicate`. |
| **View Naming** | Suffix screens `Page`, `.sheet` modals `Sheet`, bottom-anchored panels `Tray`. Name components by what they are (`TradesTable`). | **Never** suffix your own views with `View`. |
| **Network Location** | Place all API calls and network logic in `Services/` behind `HttpClientProtocol`. | **Never** call `URLSession.shared.data(from:)` directly inside SwiftUI views. |
| **Precision** | Double precision for prices/fees/averages, integer math for quantities/lots, formatted with `FormatHelpers`. | **Never** display raw floating-point numbers without `.monospacedDigit()` and formatting. |
| **Testing** | Write tests using modern Apple Swift Testing (`import Testing`, `@Suite`, `@Test`). | **Never** write new test suites using legacy `XCTest`. |
| **Commit Style** | Write descriptive natural language commit messages without conventional prefixes. | **Never** use `feat:`, `fix:`, `chore:` prefixes. |

---

## 3. SwiftData Persistence & Model Invariants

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

## 4. Pure Calculation Helpers

Place math and metric calculations in pure Swift helpers under `Helpers/`. They must be stateless, deterministic, and easily verifiable with Swift Testing:

```swift
import Foundation

nonisolated public enum TradeCalculationHelpers {
    /// Computes net realized gain in currency units
    public static func netRealizedGain(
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
    public static func winRate(winningTrades: Int, totalClosedTrades: Int) -> Double {
        guard totalClosedTrades > 0 else { return 0.0 }
        return (Double(winningTrades) / Double(totalClosedTrades)) * 100.0
    }
}
```
