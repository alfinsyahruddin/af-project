import Foundation

nonisolated public protocol HttpClientProtocol: Sendable {
    func _request<T: Codable>(
        _ url: String,
        method: HttpMethod,
        queryParams: [String: Any]?,
        body: [String: Any]?,
        formData: FormData?,
        type: T.Type
    ) async throws -> T
}

// Provide Default Value
nonisolated public extension HttpClientProtocol {
    func request<T: Codable>(
        _ url: String,
        method: HttpMethod = .get,
        queryParams: [String: Any]? = nil,
        body: [String: Any]? = nil,
        formData: FormData? = nil
    ) async throws -> T {
        return try await _request(
            url,
            method: method,
            queryParams: queryParams,
            body: body,
            formData: formData,
            type: T.self
        )
    }
}
