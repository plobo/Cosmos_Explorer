import Foundation

/// Warms the image cache ahead of scrolling. Prefetches run at background
/// priority and are cancellable as a group when the source list changes.
actor ImagePrefetcher {
    private let cache: ImageCache
    private var tasks: [URL: Task<Void, Never>] = [:]

    init(cache: ImageCache = .shared) {
        self.cache = cache
    }

    func prefetch(_ urls: [URL]) {
        for url in urls where tasks[url] == nil {
            tasks[url] = Task(priority: .background) { [cache] in
                _ = try? await cache.image(for: url)
                await self.finished(url)
            }
        }
    }

    func cancelAll() {
        for task in tasks.values {
            task.cancel()
        }
        tasks.removeAll()
    }

    private func finished(_ url: URL) {
        tasks[url] = nil
    }
}
