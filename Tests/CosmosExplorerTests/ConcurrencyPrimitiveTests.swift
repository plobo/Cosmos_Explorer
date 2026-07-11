import Foundation
import Testing
@testable import CosmosExplorer

actor Counter {
    private(set) var value = 0
    func increment() { value += 1 }
}

@Suite("Debouncer")
struct DebouncerTests {
    @Test("Bursts coalesce into a single execution")
    func coalescesBursts() async throws {
        let debouncer = Debouncer(delay: .milliseconds(50))
        let counter = Counter()

        for _ in 0..<5 {
            await debouncer.schedule {
                await counter.increment()
            }
            try await Task.sleep(for: .milliseconds(5))
        }

        try await Task.sleep(for: .milliseconds(200))
        #expect(await counter.value == 1)
    }

    @Test("Spaced calls each execute")
    func spacedCallsExecute() async throws {
        let debouncer = Debouncer(delay: .milliseconds(20))
        let counter = Counter()

        for _ in 0..<3 {
            await debouncer.schedule {
                await counter.increment()
            }
            try await Task.sleep(for: .milliseconds(80))
        }

        #expect(await counter.value == 3)
    }

    @Test("Cancel drops the pending execution")
    func cancelDropsPending() async throws {
        let debouncer = Debouncer(delay: .milliseconds(50))
        let counter = Counter()

        await debouncer.schedule {
            await counter.increment()
        }
        await debouncer.cancel()

        try await Task.sleep(for: .milliseconds(150))
        #expect(await counter.value == 0)
    }
}

@Suite("MediaHydrationUseCase task group")
struct MediaHydrationTests {
    @Test("Hydration resolves hi-res URLs for all items in parallel")
    func hydratesBatch() async throws {
        let transport = MockTransport()
        await transport.stub("/asset/", .ok(json: Fixtures.assetJSON(id: "x")))
        await transport.stub("example.com", .ok(Fixtures.pngData()))

        let client = HTTPClient(transport: transport, retryPolicy: .none)
        let service = NASAImageLibraryService(client: client)
        let cache = ImageCache(transport: transport,
                               directoryName: "HydrationTests-\(UUID().uuidString)")
        let useCase = MediaHydrationUseCase(imageLibrary: service, cache: cache)

        let items = (0..<12).map { index in
            SpaceMedia(
                id: "test-\(index)", title: "Test \(index)", description: nil,
                mediaType: .image, dateCreated: nil, keywords: [], center: nil,
                thumbnailURL: URL(string: "https://example.com/thumb-\(index).jpg"),
                hiResURL: nil, providerID: "nasa"
            )
        }

        let hydrated = await useCase.hydrate(items)

        #expect(hydrated.count == items.count)
        #expect(hydrated.allSatisfy { $0.hiResURL != nil })
        // Order must be preserved despite parallel completion.
        #expect(hydrated.map(\.id) == items.map(\.id))
        #expect(await transport.requests(matching: "/asset/") == items.count)
    }
}
