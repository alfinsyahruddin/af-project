# macOS Vertical Slice Feature

This reference implementation demonstrates how to build a complete vertical slice through every layer of an Apple-native macOS application: from SwiftData persistence in `Entities/`, to pure domain math in `Helpers/`, network communication in `Services/`, desktop components in `Components/`, and reactive views in `Pages/`.

---

## 1. Domain Model & Enum

Per our strict file segregation:
- SwiftData models and DTO structs reside in **`Entities/`**
- All enumerations reside in **`Enums/`**

### `Enums/TradeStatus.swift`
```swift
import Foundation

public enum TradeStatus: String, Codable, Sendable, CaseIterable {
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
    var profileId: UUID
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
        profileId: UUID,
        id: UUID = UUID(),
        stockCode: String,
        buyPrice: Double,
        sellPrice: Double? = nil,
        lots: Int,
        date: Date = Date(),
        status: TradeStatus = .open
    ) {
        self.profileId = profileId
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

public enum TradeCalculationHelpers {
    public static func grossGain(buyPrice: Double, sellPrice: Double, lots: Int, multiplier: Int = 100) -> Double {
        let shares = Double(lots * multiplier)
        return (sellPrice - buyPrice) * shares
    }

    public static func netGain(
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
All DTO structs reside in `Entities/`:

```swift
import Foundation

public struct RemoteTradeDTO: Codable, Sendable {
    public let id: UUID
    public let symbol: String
    public let price: Double
    public let quantity: Int

    public init(id: UUID, symbol: String, price: Double, quantity: Int) {
        self.id = id
        self.symbol = symbol
        self.price = price
        self.quantity = quantity
    }

    public func asDictionary() -> [String: Any] {
        return [
            "id": id.uuidString,
            "symbol": symbol,
            "price": price,
            "quantity": quantity
        ]
    }
}
```

### `Services/TradeSyncService.swift`
Domain API services live in `Services/`, consuming `HttpClientProtocol` (from `Classes/HttpClient/`) and `ConfigProtocol`:

```swift
import Foundation

public final class TradeSyncService: Sendable {
    private let client: HttpClientProtocol
    private let config: ConfigProtocol

    public init(client: HttpClientProtocol = URLSessionHttpClient(), config: ConfigProtocol) {
        self.client = client
        self.config = config
    }

    public func uploadTrade(trade: RemoteTradeDTO) async throws -> BaseResponse<RemoteTradeDTO> {
        try await client.request(
            config.baseURL + "/api/trades",
            method: .post,
            body: trade.asDictionary()
        )
    }
}
```

---

## 4. Desktop UI Component (`Components/TradesTableView.swift`)

A reusable desktop data table leveraging SwiftUI `Table`, `.monospacedDigit()`, and subtle hairline borders:

```swift
import SwiftUI

// App-target views stay internal: `TradeEntry` is an internal @Model, and a public
// view exposing it does not compile.
struct TradesTableView: View {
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
                .stroke(Color.white.opacity(0.12), lineWidth: 1)
        )
        .onAppear { sortedTrades = trades.sorted(using: sortOrder) }
        .onChange(of: sortOrder) { _, newOrder in sortedTrades = trades.sorted(using: newOrder) }
        .onChange(of: trades) { _, newTrades in sortedTrades = newTrades.sorted(using: sortOrder) }
    }
}
```

---

## 5. Feature View (`Pages/Home/HomeView.swift`)

The top-level screen coordinating SwiftData queries, popovers, and empty states:

```swift
import SwiftUI
import SwiftData

struct HomeView: View {
    @Environment(\.modelContext) private var modelContext
    let profileId: UUID

    @Query private var trades: [TradeEntry]
    @State private var showingAddPopover = false

    init(profileId: UUID) {
        self.profileId = profileId
        let filter = #Predicate<TradeEntry> { $0.profileId == profileId }
        _trades = Query(filter: filter, sort: \.date, order: .reverse)
    }

    var body: some View {
        VStack(spacing: 16) {
            // Header bar
            HStack {
                Text("Trade Journal")
                    .font(.title2)
                    .bold()
                Spacer()
                Button {
                    showingAddPopover = true
                } label: {
                    Label("New Trade", systemImage: "plus")
                }
                .buttonStyle(.glass) // Liquid Glass: macOS 26 deployment target
                .popover(isPresented: $showingAddPopover) {
                    TradeEntryFormPopover(profileId: profileId)
                        .padding()
                        .frame(width: 320)
                }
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
                TradesTableView(trades: trades) { selected in
                    // Handle selection
                }
            }
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
```

---

## 6. Unit Testing with Apple Swift Testing (`Tests/TradeCalculationTests.swift`)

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
