import Foundation

struct SearchResults: Sendable {
    let intent: SearchIntent
    let media: MediaPage
}

/// Universal search: classifies intent locally, fans the query out to every
/// registered provider with the search capability, merges results, and
/// records the interaction for the insights engines.
struct UniversalSearchUseCase: Sendable {
    private let registry: ProviderRegistry
    private let classifier: SearchIntentClassifier
    private let interactions: any InteractionRecording

    init(registry: ProviderRegistry,
         classifier: SearchIntentClassifier = SearchIntentClassifier(),
         interactions: any InteractionRecording) {
        self.registry = registry
        self.classifier = classifier
        self.interactions = interactions
    }

    func classify(_ query: String) -> SearchIntent {
        classifier.classify(query)
    }

    func search(query: String, mediaType: MediaType? = nil, page: Int = 1) async throws -> SearchResults {
        let intent = classifier.classify(query)
        let searchers = registry.capability((any MediaSearching).self)
        guard !searchers.isEmpty else {
            return SearchResults(intent: intent, media: .empty)
        }

        // Fan out across provider plugins; tolerate individual failures
        // unless every provider fails.
        let media = try await withThrowingTaskGroup(
            of: MediaPage?.self,
            returning: MediaPage.self
        ) { group in
            for searcher in searchers {
                group.addTask {
                    try? await searcher.searchMedia(query: query, mediaType: mediaType, page: page)
                }
            }
            var items: [SpaceMedia] = []
            var totalHits = 0
            var anySucceeded = false
            for try await pageResult in group {
                if let pageResult {
                    anySucceeded = true
                    items.append(contentsOf: pageResult.items)
                    totalHits += pageResult.totalHits
                }
            }
            guard anySucceeded else {
                throw APIError.underlying("All data providers failed for \"\(query)\".")
            }
            return MediaPage(items: items, totalHits: totalHits, page: page)
        }

        if page == 1 {
            try? await interactions.record(
                InteractionRecord(kind: .search, subject: query, category: intent.category)
            )
        }
        return SearchResults(intent: intent, media: media)
    }
}
