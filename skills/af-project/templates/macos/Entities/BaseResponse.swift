import Foundation

/// Unified API envelope matching the af-project backend `BaseResponse<T>`:
/// `{ "data": T | null, "status": Int, "message": String | null, "timestamp": ISO-8601 }`.
/// Third-party APIs with a different envelope get their own type in `Entities/`.
nonisolated public struct BaseResponse<T: Codable & Sendable>: Codable, Sendable {
    public let data: T?
    public let status: Int
    public let message: String?
    public let timestamp: Date

    public init(data: T? = nil, status: Int = 200, message: String? = nil, timestamp: Date = Date()) {
        self.data = data
        self.status = status
        self.message = message
        self.timestamp = timestamp
    }
}
