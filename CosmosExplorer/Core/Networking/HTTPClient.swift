import Foundation

/// Abstraction over the URL loading system so tests can script responses.
protocol NetworkTransport: Sendable {
    func data(for request: URLRequest) async throws -> (Data, URLResponse)
}

extension URLSession: NetworkTransport {}

/// Interface the rest of the app depends on; `HTTPClient` is the production
/// implementation and tests provide mocks.
protocol APIClient: Sendable {
    func requestData(_ endpoint: Endpoint) async throws -> Data
    func request<T: Decodable & Sendable>(
        _ endpoint: Endpoint,
        configureDecoder: (@Sendable (JSONDecoder) -> Void)?
    ) async throws -> T
}

extension APIClient {
    func request<T: Decodable & Sendable>(_ endpoint: Endpoint) async throws -> T {
        try await request(endpoint, configureDecoder: nil)
    }
}

/// Generic actor-based HTTP client: builds requests from `Endpoint`s,
/// enforces status-code handling, retries transient failures with
/// exponential backoff, and decodes into any `Decodable & Sendable` type.
actor HTTPClient: APIClient {
    private let transport: any NetworkTransport
    private let retryPolicy: RetryPolicy

    init(transport: any NetworkTransport = URLSession.shared,
         retryPolicy: RetryPolicy = .standard) {
        self.transport = transport
        self.retryPolicy = retryPolicy
    }

    func requestData(_ endpoint: Endpoint) async throws -> Data {
        var attempt = 1
        while true {
            try Task.checkCancellation()
            do {
                return try await performOnce(endpoint)
            } catch {
                let normalized = APIError.wrap(error)
                guard attempt < retryPolicy.maxAttempts,
                      retryPolicy.isRetryable(normalized) else {
                    throw normalized
                }
                try await Task.sleep(for: retryPolicy.delay(afterAttempt: attempt))
                attempt += 1
            }
        }
    }

    func request<T: Decodable & Sendable>(
        _ endpoint: Endpoint,
        configureDecoder: (@Sendable (JSONDecoder) -> Void)? = nil
    ) async throws -> T {
        let data = try await requestData(endpoint)
        let decoder = JSONDecoder()
        configureDecoder?(decoder)
        do {
            return try decoder.decode(T.self, from: data)
        } catch {
            throw APIError.wrap(error)
        }
    }

    private func performOnce(_ endpoint: Endpoint) async throws -> Data {
        let request = try endpoint.urlRequest()
        let (data, response) = try await transport.data(for: request)
        guard let http = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        guard (200..<300).contains(http.statusCode) else {
            throw APIError.httpStatus(http.statusCode, data)
        }
        return data
    }
}
