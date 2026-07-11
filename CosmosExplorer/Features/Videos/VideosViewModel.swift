import Foundation
import Observation

enum VideoTopic: String, CaseIterable, Identifiable, Sendable {
    case launches = "Launches"
    case apollo = "Apollo"
    case artemis = "Artemis"
    case mars = "Mars"
    case iss = "ISS"
    case webb = "James Webb"
    case earth = "Earth"

    var id: String { rawValue }

    /// Query sent to the NASA Image Library.
    var query: String {
        switch self {
        case .launches: "rocket launch"
        case .webb: "James Webb Space Telescope"
        default: rawValue
        }
    }

    var systemImage: String {
        switch self {
        case .launches: "flame.fill"
        case .apollo: "moon.fill"
        case .artemis: "moon.stars.fill"
        case .mars: "circle.fill"
        case .iss: "airplane"
        case .webb: "hexagon.fill"
        case .earth: "globe.americas.fill"
        }
    }
}

/// Videos tab: topic-based browsing of NASA footage (media_type=video)
/// with infinite scroll. Playback happens natively in the detail screen.
@MainActor
@Observable
final class VideosViewModel {
    var topic: VideoTopic = .launches {
        didSet {
            guard topic != oldValue else { return }
            reload()
        }
    }

    private(set) var items: [SpaceMedia] = []
    private(set) var isLoading = false
    private(set) var isLoadingMore = false
    private(set) var errorMessage: String?

    private let imageLibrary: NASAImageLibraryService
    private var page = 1
    private var totalHits = 0
    private var loadTask: Task<Void, Never>?

    init(container: AppContainer) {
        self.imageLibrary = container.nasa.imageLibrary
    }

    func loadInitial() async {
        guard items.isEmpty, !isLoading else { return }
        await load()
    }

    func refresh() async {
        await load()
    }

    func reload() {
        loadTask?.cancel()
        items = []
        errorMessage = nil
        page = 1
        loadTask = Task { [weak self] in
            guard let self else { return }
            await load()
        }
    }

    func loadMoreIfNeeded(after item: SpaceMedia) {
        let threshold = max(items.count - 4, 0)
        guard let index = items.firstIndex(where: { $0.id == item.id }),
              index >= threshold,
              items.count < totalHits,
              !isLoading, !isLoadingMore else { return }

        isLoadingMore = true
        let currentTopic = topic
        let nextPage = page + 1
        Task { [weak self] in
            guard let self else { return }
            defer { isLoadingMore = false }
            do {
                let result = try await imageLibrary.search(
                    query: currentTopic.query, mediaType: .video, page: nextPage)
                try Task.checkCancellation()
                guard topic == currentTopic else { return }
                let existing = Set(items.map(\.id))
                items.append(contentsOf: result.items.filter { !existing.contains($0.id) })
                page = nextPage
            } catch {
                // Silent; scrolling again retries.
            }
        }
    }

    private func load() async {
        isLoading = true
        errorMessage = nil
        page = 1
        let currentTopic = topic
        do {
            let result = try await imageLibrary.search(
                query: currentTopic.query, mediaType: .video, page: 1)
            try Task.checkCancellation()
            guard topic == currentTopic else { return }
            items = result.items.uniqued()
            totalHits = result.totalHits
        } catch is CancellationError {
        } catch {
            guard topic == currentTopic else { return }
            errorMessage = error.localizedDescription
            items = []
        }
        isLoading = false
    }
}
