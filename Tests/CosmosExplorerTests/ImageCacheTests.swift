import Foundation
import Testing
@testable import CosmosExplorer

@Suite("ImageCache actor")
struct ImageCacheTests {
    private func makeCache(transport: MockTransport,
                           directory: String = "ImageCacheTests-\(UUID().uuidString)") -> ImageCache {
        ImageCache(transport: transport, directoryName: directory)
    }

    @Test("Second lookup is served from memory, not the network")
    func memoryHit() async throws {
        let transport = MockTransport()
        await transport.stub("example.com", .ok(Fixtures.pngData()))
        let cache = makeCache(transport: transport)
        let url = URL(string: "https://example.com/photo.png")!

        _ = try await cache.image(for: url)
        _ = try await cache.image(for: url)

        #expect(await transport.requestCount == 1)
    }

    @Test("Disk tier survives a fresh cache instance (offline cache)")
    func diskHit() async throws {
        let directory = "ImageCacheTests-\(UUID().uuidString)"
        let url = URL(string: "https://example.com/photo.png")!

        let transport1 = MockTransport()
        await transport1.stub("example.com", .ok(Fixtures.pngData()))
        let cache1 = makeCache(transport: transport1, directory: directory)
        _ = try await cache1.image(for: url)

        // New instance, no stubs: must come from disk without networking.
        let transport2 = MockTransport()
        let cache2 = makeCache(transport: transport2, directory: directory)
        _ = try await cache2.image(for: url)

        #expect(await transport2.requestCount == 0)
        await cache2.removeAll()
    }

    @Test("Concurrent requests for one URL share a single download")
    func inFlightDeduplication() async throws {
        let transport = MockTransport()
        await transport.stub("example.com",
                             MockResponse(status: 200, data: Fixtures.pngData(),
                                          delay: .milliseconds(100)))
        let cache = makeCache(transport: transport)
        let url = URL(string: "https://example.com/photo.png")!

        try await withThrowingTaskGroup(of: Void.self) { group in
            for _ in 0..<8 {
                group.addTask {
                    _ = try await cache.image(for: url)
                }
            }
            try await group.waitForAll()
        }

        #expect(await transport.requestCount == 1)
    }

    @Test("Non-image payloads throw a decoding error")
    func badPayload() async throws {
        let transport = MockTransport()
        await transport.stub("example.com", .ok(json: "definitely not an image"))
        let cache = makeCache(transport: transport)

        await #expect(throws: (any Error).self) {
            _ = try await cache.image(for: URL(string: "https://example.com/nope.png")!)
        }
    }
}
