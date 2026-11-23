import Foundation

/// Example domain status enumeration
public enum TradeStatus: String, Codable, Sendable, CaseIterable {
    case open = "OPEN"
    case closed = "CLOSED"
}
