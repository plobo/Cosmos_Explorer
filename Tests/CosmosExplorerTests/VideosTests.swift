import Foundation
import Testing
@testable import CosmosExplorer

@Suite("Video playback resolution")
struct VideoURLResolutionTests {
    @Test("Prefers the ~medium MP4 rendition and ignores sidecar files")
    func picksStreamableRendition() async throws {
        let transport = MockTransport()
        await transport.stub("/asset/", .ok(json: Fixtures.videoAssetJSON(id: "vid-1")))
        let service = NASAImageLibraryService(
            client: HTTPClient(transport: transport, retryPolicy: .none))

        let url = try await service.videoURL(for: "vid-1")

        #expect(url?.absoluteString == "https://example.com/vid-1~medium.mp4")
    }

    @Test("Returns nil when the asset has no MP4 renditions")
    func noRendition() async throws {
        let transport = MockTransport()
        await transport.stub("/asset/", .ok(json: Fixtures.assetJSON(id: "img-1")))
        let service = NASAImageLibraryService(
            client: HTTPClient(transport: transport, retryPolicy: .none))

        let url = try await service.videoURL(for: "img-1")

        #expect(url == nil)
    }
}

@MainActor
@Suite("VideosViewModel", .serialized)
struct VideosViewModelTests {
    @Test("Initial topic loads video results")
    func initialLoad() async throws {
        let transport = MockTransport()
        await transport.stub("media_type=video",
                             .ok(json: Fixtures.imageLibrarySearchJSON(
                                ids: ["v1", "v2"], titlePrefix: "Launch",
                                mediaType: "video")))
        let container = AppContainer(inMemory: true, transport: transport,
                                     retryPolicy: .none)
        let viewModel = VideosViewModel(container: container)

        await viewModel.loadInitial()

        #expect(viewModel.items.count == 2)
        #expect(viewModel.items.allSatisfy { $0.mediaType == .video })
        #expect(viewModel.errorMessage == nil)
    }

    @Test("Switching topics reloads and cancels the previous request")
    func topicSwitch() async throws {
        let transport = MockTransport()
        await transport.stub("q=rocket%20launch",
                             .ok(json: Fixtures.imageLibrarySearchJSON(
                                ids: ["l1"], titlePrefix: "Launch", mediaType: "video")))
        await transport.stub("q=Apollo",
                             .ok(json: Fixtures.imageLibrarySearchJSON(
                                ids: ["a1", "a2", "a3"], titlePrefix: "Apollo",
                                mediaType: "video")))
        let container = AppContainer(inMemory: true, transport: transport,
                                     retryPolicy: .none)
        let viewModel = VideosViewModel(container: container)

        await viewModel.loadInitial()
        #expect(viewModel.items.count == 1)

        viewModel.topic = .apollo
        #expect(await eventually { viewModel.items.count == 3 })
        #expect(viewModel.items.allSatisfy { $0.title.hasPrefix("Apollo") })
    }
}
