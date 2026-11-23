import Foundation

/// Production URLSession-based implementation of HttpClientProtocol
public final class URLSessionHttpClient: HttpClientProtocol {
    private let session: URLSession
    private let decoder: JSONDecoder

    public init(
        session: URLSession = .shared,
        decoder: JSONDecoder = JSONDecoder()
    ) {
        self.session = session
        self.decoder = decoder
        self.decoder.dateDecodingStrategy = .iso8601
    }

    public func _request<T: Codable>(
        _ url: String,
        method: HttpMethod,
        queryParams: [String: Any]?,
        body: [String: Any]?,
        formData: FormData?,
        type: T.Type
    ) async throws -> T {
        guard var components = URLComponents(string: url) else {
            throw AppNetworkError.invalidURL(url)
        }

        if let queryParams = queryParams, !queryParams.isEmpty {
            var items = components.queryItems ?? []
            for (key, value) in queryParams {
                items.append(URLQueryItem(name: key, value: "\(value)"))
            }
            components.queryItems = items
        }

        guard let targetURL = components.url else {
            throw AppNetworkError.invalidURL(url)
        }

        var request = URLRequest(url: targetURL)
        request.httpMethod = method.rawValue
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        if let formData = formData {
            let boundary = "Boundary-\(UUID().uuidString)"
            request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
            request.httpBody = formData.encode(boundary: boundary)
        } else if let body = body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONSerialization.data(withJSONObject: body)
        }

        do {
            let (data, rawResponse) = try await session.data(for: request)
            guard let httpResponse = rawResponse as? HTTPURLResponse else {
                throw AppNetworkError.invalidResponse
            }

            guard (200...299).contains(httpResponse.statusCode) else {
                throw AppNetworkError.httpError(statusCode: httpResponse.statusCode, data: data)
            }

            return try decoder.decode(T.self, from: data)
        } catch let error as AppNetworkError {
            throw error
        } catch let error as DecodingError {
            throw AppNetworkError.decodingError(error)
        } catch {
            throw AppNetworkError.transportError(error)
        }
    }
}
