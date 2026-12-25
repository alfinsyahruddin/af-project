import Foundation

/// Unified API envelope matching the af-project backend `BaseResponse<T>`:
/// `{ "data": T | null, "status": Int, "message": String | null, "timestamp": ISO-8601 }`.
/// Third-party APIs with a different envelope get their own type in `Entities/`.
/// `nonisolated`, like every type in a server response: it is decoded off the main actor.
nonisolated struct BaseResponse<T: Codable & Sendable>: Codable {
    let data: T?
    let status: Int
    let message: String?
    let timestamp: Date

    init(data: T? = nil, status: Int = 200, message: String? = nil, timestamp: Date = Date()) {
        self.data = data
        self.status = status
        self.message = message
        self.timestamp = timestamp
    }
}
