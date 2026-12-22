import Foundation

/// Centralized networking and HTTP errors
nonisolated public enum AppNetworkError: Error, LocalizedError, Sendable {
    case invalidURL(String)
    case invalidResponse
    case httpError(statusCode: Int, data: Data?)
    case decodingError(Error)
    case transportError(Error)

    public var errorDescription: String? {
        switch self {
        case .invalidURL(let url):
            return "Invalid target URL: \(url)"
        case .invalidResponse:
            return "Received an invalid non-HTTP response from server."
        case .httpError(let code, _):
            return "HTTP request failed with status code: \(code)"
        case .decodingError(let error):
            return "Failed to decode server response payload: \(error.localizedDescription)"
        case .transportError(let error):
            return "Network transport failure: \(error.localizedDescription)"
        }
    }
}
