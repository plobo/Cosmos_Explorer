import Foundation
import Testing
@testable import CosmosExplorer

@Suite("HTTPClient retry logic")
struct HTTPClientRetryTests {
    private let fastRetry = RetryPolicy(
        maxAttempts: 3,
        baseDelay: .milliseconds(5),
        multiplier: 1.0,
        jitterFraction: 0
    )

    @Test("Transient 500s are retried until success")
    func retriesServerErrors() async throws {
        let transport = MockTransport()
        await transport.stub("example.com",
                             .status(500), .status(500), .ok(json: #"{"value": 42}"#))
        let client = HTTPClient(transport: transport, retryPolicy: fastRetry)

        struct Payload: Decodable, Sendable { let value: Int }
        let endpoint = Endpoint(baseURL: URL(string: "https://example.com")!, path: "/data")
        let payload: Payload = try await client.request(endpoint)

        #expect(payload.value == 42)
        #expect(await transport.requestCount == 3)
    }

    @Test("Rate limiting (429) is retried")
    func retriesRateLimit() async throws {
        let transport = MockTransport()
        await transport.stub("example.com", .status(429), .ok(json: "{}"))
        let client = HTTPClient(transport: transport, retryPolicy: fastRetry)

        let endpoint = Endpoint(baseURL: URL(string: "https://example.com")!, path: "/data")
        _ = try await client.requestData(endpoint)

        #expect(await transport.requestCount == 2)
    }

    @Test("Client errors (404) fail immediately without retry")
    func doesNotRetryClientErrors() async throws {
        let transport = MockTransport()
        await transport.stub("example.com", .status(404))
        let client = HTTPClient(transport: transport, retryPolicy: fastRetry)

        let endpoint = Endpoint(baseURL: URL(string: "https://example.com")!, path: "/data")
        await #expect(throws: APIError.self) {
            _ = try await client.requestData(endpoint)
        }
        #expect(await transport.requestCount == 1)
    }

    @Test("Exhausted retries surface the last error")
    func exhaustsRetries() async throws {
        let transport = MockTransport()
        await transport.stub("example.com", .status(503))
        let client = HTTPClient(transport: transport, retryPolicy: fastRetry)

        let endpoint = Endpoint(baseURL: URL(string: "https://example.com")!, path: "/data")
        await #expect(throws: APIError.self) {
            _ = try await client.requestData(endpoint)
        }
        #expect(await transport.requestCount == 3)
    }

    @Test("Cancellation propagates and stops retrying")
    func cancellationStopsRetries() async throws {
        let transport = MockTransport()
        await transport.stub("example.com",
                             MockResponse(status: 200, data: Data(), delay: .seconds(10)))
        let client = HTTPClient(transport: transport, retryPolicy: fastRetry)

        let endpoint = Endpoint(baseURL: URL(string: "https://example.com")!, path: "/slow")
        let task = Task {
            _ = try await client.requestData(endpoint)
        }
        try await Task.sleep(for: .milliseconds(50))
        task.cancel()

        await #expect(throws: (any Error).self) {
            _ = try await task.value
        }
        #expect(await transport.requestCount <= 1)
    }

    @Test("Decoding failures are wrapped as APIError and not retried")
    func decodingFailure() async throws {
        let transport = MockTransport()
        await transport.stub("example.com", .ok(json: "not json"))
        let client = HTTPClient(transport: transport, retryPolicy: fastRetry)

        struct Payload: Decodable, Sendable { let value: Int }
        let endpoint = Endpoint(baseURL: URL(string: "https://example.com")!, path: "/data")
        await #expect(throws: APIError.self) {
            let _: Payload = try await client.request(endpoint)
        }
        #expect(await transport.requestCount == 1)
    }
}
