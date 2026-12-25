import Foundation

/// Example domain status enumeration
enum TradeStatus: String, Codable, CaseIterable {
    case open = "OPEN"
    case closed = "CLOSED"
}
