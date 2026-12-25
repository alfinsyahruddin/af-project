import Foundation

/// Centralized networking and HTTP errors
enum AppNetworkError: Error, LocalizedError {
    case invalidURL(String)
    case invalidResponse
    case httpError(statusCode: Int, data: Data?)
    case decodingError(Error)
    case transportError(Error)

    var statusCode: Int? {
        if case .httpError(let code, _) = self { return code }
        return nil
    }

    var errorDescription: String? {
        switch self {
        case .invalidURL(let url):
            return "Invalid target URL: \(url)"
        case .invalidResponse:
            return "Received an invalid non-HTTP response from server."
        case .httpError(let code, let data):
            // The backend envelope explains the failure in `message`.
            if let data, let message = try? JSONDecoder().decode(ErrorBody.self, from: data).message {
                return message
            }
            return "HTTP request failed with status code: \(code)"
        case .decodingError(let error):
            return "Failed to decode server response payload: \(error.localizedDescription)"
        case .transportError(let error):
            return "Network transport failure: \(error.localizedDescription)"
        }
    }
}
