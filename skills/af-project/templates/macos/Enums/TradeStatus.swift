import Foundation

/// Example domain status enumeration
nonisolated public enum TradeStatus: String, Codable, Sendable, CaseIterable {
    case open = "OPEN"
    case closed = "CLOSED"
}
