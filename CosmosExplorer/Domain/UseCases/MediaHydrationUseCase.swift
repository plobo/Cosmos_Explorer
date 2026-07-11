import Foundation

/// Concurrency Scenario 2: a search returns up to 50 assets; a throwing
/// task group hydrates each one — resolving the high-resolution rendition
/// and warming the thumbnail cache in a *nested* `async let` — giving
/// nested structured concurrency with bounded parallelism.
struct MediaHydrationUseCase: Sendable {
    private let imageLibrary: NASAImageLibraryService
    private let cache: ImageCache

    init(imageLibrary: NASAImageLibraryService, cache: ImageCache = .shared) {
        self.imageLibrary = imageLibrary
        self.cache = cache
    }

    func hydrate(_ items: [SpaceMedia], maxConcurrent: Int = 6) async -> [SpaceMedia] {
        await withTaskGroup(of: (Int, SpaceMedia).self, returning: [SpaceMedia].self) { group in
            var results = items
            var iterator = items.enumerated().makeIterator()
            var inFlight = 0

            func addNext() {
                guard let (index, item) = iterator.next() else { return }
                inFlight += 1
                group.addTask { [imageLibrary, cache] in
                    // Nested structured concurrency: metadata (hi-res URL)
                    // and thumbnail warm-up run in parallel per item.
                    async let hiRes = try? imageLibrary.hiResURL(for: item.id)
                    async let warmed: Void = {
                        if let thumb = item.thumbnailURL {
                            _ = try? await cache.image(for: thumb)
                        }
                    }()

                    var hydrated = item
                    if item.mediaType == .image, item.providerID == "nasa",
                       !item.id.hasPrefix("apod-"), !item.id.hasPrefix("rover-") {
                        hydrated.hiResURL = await hiRes ?? item.hiResURL
                    }
                    _ = await warmed
                    return (index, hydrated)
                }
            }

            // Sliding window keeps at most `maxConcurrent` children alive.
            for _ in 0..<min(maxConcurrent, items.count) {
                addNext()
            }
            while inFlight > 0 {
                guard let (index, hydrated) = await group.next() else { break }
                inFlight -= 1
                results[index] = hydrated
                if Task.isCancelled { continue }
                addNext()
            }
            return results
        }
    }
}
