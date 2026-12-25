# Apple Vertical Slice Feature

This reference implementation demonstrates how to build a complete vertical slice through every layer of an Apple-native app: from SwiftData persistence in `Entities/`, to pure domain math in `Helpers/`, network communication in `Services/`, components in `Components/`, and reactive screens in `Pages/`. The trade journal is only an example.

---

## 1. Domain Model & Enum

Per our strict file segregation:
- SwiftData models and DTO structs reside in **`Entities/`**
- All enumerations reside in **`Enums/`**

### `Enums/TradeStatus.swift`
```swift
import Foundation

enum TradeStatus: String, Codable, CaseIterable {
    case open = "OPEN"
    case closed = "CLOSED"
}
```

### `Entities/TradeEntry.swift`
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

---

## 2. Pure Calculation Helper (`Helpers/TradeCalculationHelpers.swift`)

Domain math runs deterministically without UI or database dependencies:

```swift
import Foundation

enum TradeCalculationHelpers {
    static func grossGain(buyPrice: Double, sellPrice: Double, lots: Int, multiplier: Int = 100) -> Double {
        let shares = Double(lots * multiplier)
        return (sellPrice - buyPrice) * shares
    }

    static func netGain(
        buyPrice: Double,
        sellPrice: Double,
        lots: Int,
        buyFeeRate: Double = 0.0015,
        sellFeeRate: Double = 0.0025,
        multiplier: Int = 100
    ) -> Double {
        let shares = Double(lots * multiplier)
        let buyAmount = buyPrice * shares
        let sellAmount = sellPrice * shares
        let buyFee = buyAmount * buyFeeRate
        let sellFee = sellAmount * sellFeeRate
        return (sellAmount - sellFee) - (buyAmount + buyFee)
    }
}
```

---

## 3. Remote DTO & API Service

### `Entities/RemoteTradeDTO.swift`
All DTO structs reside in `Entities/`. This one comes back in a response, so it is `nonisolated`:

```swift
import Foundation

nonisolated struct RemoteTradeDTO: Codable {
    let id: UUID
    let symbol: String
    let price: Double
    let quantity: Int

    init(id: UUID, symbol: String, price: Double, quantity: Int) {
        self.id = id
        self.symbol = symbol
        self.price = price
        self.quantity = quantity
    }

    func asDictionary() -> [String: Any] {
        return [
            "id": id.uuidString,
            "symbol": symbol,
            "price": price,
            "quantity": quantity
        ]
    }
}
```

### `Services/TradeSyncServiceProtocol.swift`
```swift
protocol TradeSyncServiceProtocol {
    func uploadTrade(trade: RemoteTradeDTO) async throws -> BaseResponse<RemoteTradeDTO>
}
```

### `Services/TradeSyncService.swift`
Domain API services live in `Services/`. Dependencies are protocol-typed parameters with defaults:

```swift
import Foundation

final class TradeSyncService: TradeSyncServiceProtocol {
    private let client: HttpClientProtocol
    private let config: ConfigProtocol

    init(client: HttpClientProtocol = URLSessionHttpClient(), config: ConfigProtocol = Config()) {
        self.client = client
        self.config = config
    }

    func uploadTrade(trade: RemoteTradeDTO) async throws -> BaseResponse<RemoteTradeDTO> {
        try await client.request(
            config.baseURL + "/api/trades",
            method: .post,
            body: trade.asDictionary()
        )
    }
}
```

---

## 4. UI Component (`Components/TradesTable.swift`)

A reusable data table using SwiftUI `Table`, `.monospacedDigit()` and hairline borders. `Table` shows all columns on Mac and iPad; on iPhone it collapses to the first column, so give a shared page a compact row layout there:

```swift
import SwiftUI

// App-target views stay internal: `TradeEntry` is an internal @Model, and a public
// view exposing it does not compile.
struct TradesTable: View {
    let trades: [TradeEntry]
    let onSelect: (TradeEntry) -> Void

    @State private var sortOrder = [KeyPathComparator(\TradeEntry.date, order: .reverse)]
    // Sorted once per input change, never inside `body` (keeps rendering O(1) per frame).
    @State private var sortedTrades: [TradeEntry] = []

    var body: some View {
        Table(sortedTrades, sortOrder: $sortOrder) {
            TableColumn("Date", value: \.date) { trade in
                Text(trade.date, style: .date)
                    .foregroundStyle(.secondary)
            }
            .width(min: 80, ideal: 100)

            TableColumn("Symbol", value: \.stockCode) { trade in
                Text(trade.stockCode)
                    .bold()
            }
            .width(min: 70, ideal: 80)

            TableColumn("Lots", value: \.lots) { trade in
                Text(FormatHelpers.lotText(trade.lots))
                    .monospacedDigit()
            }
            .width(min: 60, ideal: 80)

            TableColumn("Buy Price", value: \.buyPrice) { trade in
                Text(FormatHelpers.currencyText(trade.buyPrice))
                    .monospacedDigit()
            }
            .width(min: 90, ideal: 110)

            TableColumn("Status") { trade in
                StatusBadge(status: trade.status)
            }
            .width(min: 70, ideal: 90)
        }
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.primary.opacity(0.12), lineWidth: 1)
        )
        .onAppear { sortedTrades = trades.sorted(using: sortOrder) }
        .onChange(of: sortOrder) { _, newOrder in sortedTrades = trades.sorted(using: newOrder) }
        .onChange(of: trades) { _, newTrades in sortedTrades = newTrades.sorted(using: sortOrder) }
    }
}
```

---

## 5. Feature Page (`Pages/Trades/TradesPage.swift`)

A screen coordinating SwiftData queries, a bottom tray, and empty states. `TradeEntryFormTray` and `StatusBadge` are components of the feature, not shown here:

```swift
import SwiftUI
import SwiftData

struct TradesPage: View {
    @Environment(\.modelContext) private var modelContext

    @Query(sort: \TradeEntry.date, order: .reverse) private var trades: [TradeEntry]
    @State private var showingAddTray = false

    var body: some View {
        VStack(spacing: 16) {
            // Header bar
            HStack {
                Text("Trade Journal")
                    .font(.title2)
                    .bold()
                Spacer()
                Button {
                    showingAddTray = true
                } label: {
                    Label("New Trade", systemImage: "plus")
                }
                .buttonStyle(.glass) // Liquid Glass: iOS 27 and macOS 27 deployment targets
            }
            .padding(.horizontal)

            // Content Area
            if trades.isEmpty {
                ContentUnavailableView(
                    "No Trades Recorded",
                    systemImage: "chart.line.uptrend.xyaxis",
                    description: Text("Add your first trade record using the New Trade button.")
                )
                .frame(maxHeight: .infinity)
            } else {
                TradesTable(trades: trades) { selected in
                    // Handle selection
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .bottom) {
            if showingAddTray {
                TradeEntryFormTray(isPresented: $showingAddTray)
                    .padding()
                    .frame(width: 320)
                    .glassEffect(in: .rect(cornerRadius: 14))
                    .padding()
            }
        }
    }
}
```

---

## 6. Unit Testing with Swift Testing (`<AppName>Tests/Helpers/TradeCalculationTests.swift`)

Modern testing using `@Suite` and `@Test`:

```swift
import Testing
@testable import TradingJournal

@Suite("Trade Calculation Tests")
struct TradeCalculationTests {
    @Test("Gross gain calculation computes accurately")
    func testGrossGain() {
        let gain = TradeCalculationHelpers.grossGain(
            buyPrice: 1000.0,
            sellPrice: 1100.0,
            lots: 10,
            multiplier: 100
        )
        // 10 lots * 100 shares = 1,000 shares * 100 pts = 100,000
        #expect(gain == 100_000.0)
    }

    @Test("Net gain accurately subtracts buy and sell commission fees")
    func testNetGainWithFees() {
        let net = TradeCalculationHelpers.netGain(
            buyPrice: 10_000.0,
            sellPrice: 10_000.0,
            lots: 1,
            buyFeeRate: 0.0015,
            sellFeeRate: 0.0025,
            multiplier: 100
        )
        // Buy = 1,000,000 * 0.15% = 1,500 fee
        // Sell = 1,000,000 * 0.25% = 2,500 fee
        // Total fees = 4,000 -> Net = -4,000
        #expect(net == -4_000.0)
    }
}
```
