import Foundation

/// Production URLSession-based implementation of HttpClientProtocol.
/// Requests to `config.baseURL` carry the access token, refresh it once on 401,
/// and sign the user out when the server still refuses. Timeouts (408) are retried.
final class URLSessionHttpClient: HttpClientProtocol {
    /// True inside the token refresh request, which must not start another refresh.
    @TaskLocal private static var isRefreshingToken = false

    private let session: URLSession
    private let decoder: JSONDecoder
    private let localStorage: LocalStorageProtocol
    private let globalState: GlobalStateProtocol
    private let config: ConfigProtocol
    private let tokenRefresher: TokenRefresher
    private let retryDelay: Duration
    private let retryLimit = 3
    private let logger = HttpLogger()

    /// - Parameter decoder: A fully configured decoder. When omitted, a decoder using
    ///   ISO-8601 dates (matching the backend envelope) is created. An injected decoder is
    ///   used as-is and never mutated.
    init(
        session: URLSession = .shared,
        decoder: JSONDecoder? = nil,
        localStorage: LocalStorageProtocol = LocalStorage(),
        globalState: GlobalStateProtocol = GlobalState.shared,
        config: ConfigProtocol = Config(),
        tokenRefresher: TokenRefresher = .shared,
        retryDelay: Duration = .seconds(1)
    ) {
        self.session = session
        self.localStorage = localStorage
        self.globalState = globalState
        self.config = config
        self.tokenRefresher = tokenRefresher
        self.retryDelay = retryDelay
        if let decoder {
            self.decoder = decoder
        } else {
            let defaultDecoder = JSONDecoder()
            defaultDecoder.dateDecodingStrategy = .iso8601
            self.decoder = defaultDecoder
        }
    }

    func _request<T: Codable & Sendable>(
        _ url: String,
        method: HttpMethod,
        queryParams: [String: Any]?,
        body: [String: Any]?,
        formData: FormData?,
        type: T.Type
    ) async throws -> T {
        let request = try makeRequest(url, method: method, queryParams: queryParams, body: body, formData: formData)

        do {
            let (data, response) = try await send(request)

            guard (200...299).contains(response.statusCode) else {
                if response.statusCode == 401, isOwnAPI(request.url) {
                    globalState.isAlreadyLogin = false
                }
                throw AppNetworkError.httpError(statusCode: response.statusCode, data: data)
            }

            return try await decode(data)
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

// MARK: - Response
private extension URLSessionHttpClient {
    /// Responses can be large, so they are parsed off the main actor.
    @concurrent
    func decode<T: Codable & Sendable>(_ data: Data) async throws -> T {
        try decoder.decode(T.self, from: data)
    }
}

// MARK: - Request
private extension URLSessionHttpClient {
    func makeRequest(
        _ url: String,
        method: HttpMethod,
        queryParams: [String: Any]?,
        body: [String: Any]?,
        formData: FormData?
    ) throws -> URLRequest {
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

        return request
    }

    /// The access token is only ever sent to the app's own server.
    func isOwnAPI(_ url: URL?) -> Bool {
        guard let url, let base = URL(string: config.baseURL) else { return false }
        return url.scheme == base.scheme && url.host() == base.host() && url.port == base.port
    }
}

// MARK: - Send, Retry & Refresh
private extension URLSessionHttpClient {
    func send(_ original: URLRequest) async throws -> (Data, HTTPURLResponse) {
        let isOwnAPI = isOwnAPI(original.url)
        var retryCount = 0
        var didRefreshToken = false

        while true {
            var request = original
            let accessToken = isOwnAPI ? localStorage.get(key: .accessToken, type: String.self) : nil
            if let accessToken {
                request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
            }

            let (data, rawResponse) = try await session.data(for: request)
            guard let response = rawResponse as? HTTPURLResponse else {
                throw AppNetworkError.invalidResponse
            }
            logger.log(request, statusCode: response.statusCode)

            if response.statusCode == 408, retryCount < retryLimit {
                retryCount += 1
                try await Task.sleep(for: retryDelay)
                continue
            }

            if response.statusCode == 401, isOwnAPI, !didRefreshToken, !Self.isRefreshingToken,
               await refreshToken(replacing: accessToken) {
                didRefreshToken = true
                continue
            }

            return (data, response)
        }
    }

    /// - Parameter staleToken: The access token the server refused.
    /// - Returns: True when there is a newer token to retry with.
    func refreshToken(replacing staleToken: String?) async -> Bool {
        await tokenRefresher.refresh { [self] in
            // Another request may have refreshed it while this one was in flight.
            let current = localStorage.get(key: .accessToken, type: String.self)
            if current != nil, current != staleToken { return true }

            guard let refreshToken = localStorage.get(key: .refreshToken, type: String.self) else { return false }
            let tokenService = TokenService(httpClient: self, config: config)

            do {
                let response = try await Self.$isRefreshingToken.withValue(true) {
                    try await tokenService.refreshToken(refreshToken: refreshToken)
                }
                guard let token = response.data else { return false }
                localStorage.set(key: .accessToken, value: token.accessToken)
                localStorage.set(key: .refreshToken, value: token.refreshToken)
                return true
            } catch {
                return false
            }
        }
    }
}
