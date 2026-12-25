import Foundation

protocol HttpClientProtocol {
    func _request<T: Codable & Sendable>(
        _ url: String,
        method: HttpMethod,
        queryParams: [String: Any]?,
        body: [String: Any]?,
        formData: FormData?,
        type: T.Type
    ) async throws -> T
}

// Provide Default Value
extension HttpClientProtocol {
    func request<T: Codable & Sendable>(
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
