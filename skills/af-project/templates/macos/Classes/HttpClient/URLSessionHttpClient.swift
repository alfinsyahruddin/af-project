import Foundation

/// Production URLSession-based implementation of HttpClientProtocol
nonisolated public final class URLSessionHttpClient: HttpClientProtocol {
    private let session: URLSession
    private let decoder: JSONDecoder

    /// - Parameter decoder: A fully configured decoder. When omitted, a decoder using
    ///   ISO-8601 dates (matching the backend envelope) is created. An injected decoder is
    ///   used as-is and never mutated.
    public init(session: URLSession = .shared, decoder: JSONDecoder? = nil) {
        self.session = session
        if let decoder {
            self.decoder = decoder
        } else {
            let defaultDecoder = JSONDecoder()
            defaultDecoder.dateDecodingStrategy = .iso8601
            self.decoder = defaultDecoder
        }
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

        if let queryParams, !queryParams.isEmpty {
            var items = components.queryItems ?? []
            // Sorted keys keep URLs deterministic (stable cache keys and logs).
            for key in queryParams.keys.sorted() {
                if let value = queryParams[key] {
                    items.append(URLQueryItem(name: key, value: "\(value)"))
                }
            }
            components.queryItems = items
        }

        guard let targetURL = components.url else {
            throw AppNetworkError.invalidURL(url)
        }

        var request = URLRequest(url: targetURL)
        request.httpMethod = method.rawValue
        request.setValue("application/json", forHTTPHeaderField: "Accept")

        if let formData {
            let boundary = "Boundary-\(UUID().uuidString)"
            request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
            request.httpBody = formData.encode(boundary: boundary)
        } else if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            do {
                request.httpBody = try JSONSerialization.data(withJSONObject: body)
            } catch {
                throw AppNetworkError.transportError(error)
            }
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
        } catch is CancellationError {
            // Cancellation is not a failure: let structured concurrency see it as such.
            throw CancellationError()
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        } catch let error as DecodingError {
            throw AppNetworkError.decodingError(error)
        } catch {
            throw AppNetworkError.transportError(error)
        }
    }
}
