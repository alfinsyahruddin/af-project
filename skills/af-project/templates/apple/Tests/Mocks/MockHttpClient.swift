import Foundation
@testable import <AppName>

/// Immutable mock that answers every request the same way.
struct MockHttpClient: HttpClientProtocol {
    let responseData: Data
    let statusCode: Int

    init(responseData: Data = Data(), statusCode: Int = 200) {
        self.responseData = responseData
        self.statusCode = statusCode
    }

    func _request<T: Codable & Sendable>(
        _ url: String,
        method: HttpMethod,
        queryParams: [String: Any]?,
        body: [String: Any]?,
        formData: FormData?,
        type: T.Type
    ) async throws -> T {
        guard (200...299).contains(statusCode) else {
            throw AppNetworkError.httpError(statusCode: statusCode, data: responseData)
        }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(T.self, from: responseData)
    }
}
