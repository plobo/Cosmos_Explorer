import Foundation
import Observation

/// NASA Gallery: category browsing with infinite scroll, pull-to-refresh,
/// and background thumbnail prefetching one page ahead.
@MainActor
@Observable
final class GalleryViewModel {
    var category: GalleryCategory = .apod {
        didSet {
            guard category != oldValue else { return }
            reload()
        }
    }

    private(set) var items: [SpaceMedia] = []
    private(set) var isLoading = false
    private(set) var isLoadingMore = false
    private(set) var errorMessage: String?
    private(set) var hasMore = true

    private let useCase: GalleryUseCase
    private let prefetcher: ImagePrefetcher
    private var page = 1
    private var loadTask: Task<Void, Never>?

    init(container: AppContainer) {
        self.useCase = container.galleryUseCase
        self.prefetcher = ImagePrefetcher()
        // Automation hook: `-galleryCategory "James Webb"` preselects a
        // category at launch (no didSet fires from init assignments).
        if let raw = UserDefaults.standard.string(forKey: "galleryCategory"),
           let preselected = GalleryCategory(rawValue: raw) {
            category = preselected
        }
    }

    func loadInitial() async {
        guard items.isEmpty, !isLoading else { return }
        await load(reset: true)
    }

    func refresh() async {
        await load(reset: true)
    }

    func reload() {
        loadTask?.cancel()
        items = []
        errorMessage = nil
        hasMore = true
        page = 1
        let task = Task { [weak self] in
            guard let self else { return }
            await load(reset: true)
        }
        loadTask = task
    }

    func loadMoreIfNeeded(after item: SpaceMedia) {
        // Trigger one row (2 cells) before the end for seamless scrolling.
        let threshold = max(items.count - 4, 0)
        guard let index = items.firstIndex(where: { $0.id == item.id }),
              index >= threshold,
              hasMore, !isLoading, !isLoadingMore else { return }

        isLoadingMore = true
        let nextPage = page + 1
        let currentCategory = category
        Task { [weak self] in
            guard let self else { return }
            defer { isLoadingMore = false }
            do {
                let result = try await useCase.page(for: currentCategory, page: nextPage)
                try Task.checkCancellation()
                guard category == currentCategory else { return }
                appendDeduplicated(result.items)
                page = nextPage
                hasMore = !result.items.isEmpty
                await prefetchThumbnails(for: result.items)
            } catch is CancellationError {
            } catch {
                hasMore = false
            }
        }
    }

    private func load(reset: Bool) async {
        if reset {
            page = 1
            hasMore = true
        }
        isLoading = true
        errorMessage = nil
        let currentCategory = category
        do {
            let result = try await useCase.page(for: currentCategory, page: 1)
            try Task.checkCancellation()
            guard category == currentCategory else { return }
            items = result.items.uniqued()
            hasMore = !result.items.isEmpty
            isLoading = false
            await prefetchThumbnails(for: result.items)
        } catch is CancellationError {
        } catch {
            guard category == currentCategory else { return }
            errorMessage = error.localizedDescription
            items = []
            isLoading = false
        }
    }

    private func appendDeduplicated(_ newItems: [SpaceMedia]) {
        let existing = Set(items.map(\.id))
        items.append(contentsOf: newItems.filter { !existing.contains($0.id) })
    }

    private func prefetchThumbnails(for items: [SpaceMedia]) async {
        let urls = items.compactMap(\.thumbnailURL)
        await prefetcher.prefetch(urls)
    }
}
