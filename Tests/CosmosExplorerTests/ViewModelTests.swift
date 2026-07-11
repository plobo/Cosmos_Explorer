import Foundation
import Testing
@testable import CosmosExplorer

@MainActor
@Suite("SearchViewModel", .serialized)
struct SearchViewModelTests {
    private func makeContainer(transport: MockTransport) -> AppContainer {
        AppContainer(inMemory: true, transport: transport, retryPolicy: .none)
    }

    @Test("Typing debounces, searches, and classifies intent")
    func searchFlow() async throws {
        let transport = MockTransport()
        await transport.stub("q=mars",
                             .ok(json: Fixtures.imageLibrarySearchJSON(
                                ids: ["m1", "m2"], titlePrefix: "Mars")))
        await transport.stub("/asset/", .ok(json: Fixtures.assetJSON(id: "m")))
        let container = makeContainer(transport: transport)
        let viewModel = SearchViewModel(container: container)

        viewModel.query = "mars"

        #expect(await eventually { viewModel.results.count == 2 })
        guard case .planet(let planet) = viewModel.intent else {
            Issue.record("Expected planet intent, got \(String(describing: viewModel.intent))")
            return
        }
        #expect(planet == .mars)

        // The search interaction was recorded for the insights engines.
        let events = try await container.interactionRepository.events(since: nil)
        #expect(events.contains { $0.kind == .search && $0.subject == "mars" })
    }

    @Test("Newer queries cancel in-flight searches")
    func cancellationOnNewQuery() async throws {
        let transport = MockTransport()
        // Mars is slow; Jupiter is fast — the late Mars response must not
        // clobber the Jupiter results.
        await transport.stub("q=mars",
                             MockResponse(status: 200,
                                          data: Data(Fixtures.imageLibrarySearchJSON(
                                            ids: ["m1"], titlePrefix: "Mars").utf8),
                                          delay: .milliseconds(600)))
        await transport.stub("q=jupiter",
                             .ok(json: Fixtures.imageLibrarySearchJSON(
                                ids: ["j1", "j2", "j3"], titlePrefix: "Jupiter")))
        await transport.stub("/asset/", .ok(json: Fixtures.assetJSON(id: "x")))
        let container = makeContainer(transport: transport)
        let viewModel = SearchViewModel(container: container)

        viewModel.query = "mars"
        try await Task.sleep(for: .milliseconds(50))
        viewModel.query = "jupiter"

        #expect(await eventually { viewModel.results.count == 3 })
        try await Task.sleep(for: .milliseconds(800))
        // Still Jupiter's results after Mars' slow response arrives.
        #expect(viewModel.results.count == 3)
        #expect(viewModel.results.allSatisfy { $0.title.hasPrefix("Jupiter") })
    }

    @Test("Clearing the query returns to the home feed")
    func clearingQuery() async throws {
        let transport = MockTransport()
        await transport.stub("q=mars",
                             .ok(json: Fixtures.imageLibrarySearchJSON(ids: ["m1"])))
        await transport.stub("/asset/", .ok(json: Fixtures.assetJSON(id: "m")))
        let container = makeContainer(transport: transport)
        let viewModel = SearchViewModel(container: container)

        viewModel.query = "mars"
        #expect(await eventually { !viewModel.results.isEmpty })

        viewModel.query = ""
        #expect(viewModel.isShowingHome)
        #expect(viewModel.results.isEmpty)
        #expect(viewModel.intent == nil)
    }
}

@MainActor
@Suite("GalleryViewModel", .serialized)
struct GalleryViewModelTests {
    @Test("Initial APOD page loads and maps to media")
    func initialLoad() async throws {
        let transport = MockTransport()
        await transport.stub("planetary/apod", .ok(json: Fixtures.apodJSON(count: 3)))
        let container = AppContainer(inMemory: true, transport: transport,
                                     retryPolicy: .none)
        let viewModel = GalleryViewModel(container: container)

        await viewModel.loadInitial()

        #expect(viewModel.items.count == 3)
        #expect(viewModel.items.allSatisfy { $0.id.hasPrefix("apod-") })
        #expect(viewModel.errorMessage == nil)
    }

    @Test("Failures surface an error message with retry support")
    func failureSurfacesError() async throws {
        let transport = MockTransport()
        await transport.stub("planetary/apod", .status(429))
        let container = AppContainer(inMemory: true, transport: transport,
                                     retryPolicy: .none)
        let viewModel = GalleryViewModel(container: container)

        await viewModel.loadInitial()

        #expect(viewModel.items.isEmpty)
        #expect(viewModel.errorMessage != nil)
    }

    @Test("Switching categories reloads content")
    func categorySwitch() async throws {
        let transport = MockTransport()
        await transport.stub("planetary/apod", .ok(json: Fixtures.apodJSON(count: 2)))
        await transport.stub("q=James%20Webb",
                             .ok(json: Fixtures.imageLibrarySearchJSON(
                                ids: ["w1", "w2", "w3", "w4"], titlePrefix: "Webb")))
        await transport.stub("/asset/", .ok(json: Fixtures.assetJSON(id: "w")))
        let container = AppContainer(inMemory: true, transport: transport,
                                     retryPolicy: .none)
        let viewModel = GalleryViewModel(container: container)

        await viewModel.loadInitial()
        #expect(viewModel.items.count == 2)

        viewModel.category = .jamesWebb
        #expect(await eventually { viewModel.items.count == 4 })
        #expect(viewModel.items.allSatisfy { $0.title.hasPrefix("Webb") })
    }
}
