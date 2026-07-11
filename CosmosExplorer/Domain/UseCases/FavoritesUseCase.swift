import Foundation

/// Favorites orchestration: persists through the repository and records the
/// interaction so the insights engines can learn category affinity.
struct FavoritesUseCase: Sendable {
    private let store: any FavoritesStoring
    private let interactions: any InteractionRecording

    init(store: any FavoritesStoring, interactions: any InteractionRecording) {
        self.store = store
        self.interactions = interactions
    }

    func favorites() async throws -> [FavoriteRecord] {
        try await store.favorites()
    }

    func isFavorite(id: String) async -> Bool {
        await store.isFavorite(id: id)
    }

    @discardableResult
    func toggle(_ record: FavoriteRecord) async throws -> Bool {
        if await store.isFavorite(id: record.id) {
            try await store.remove(id: record.id)
            return false
        }
        try await store.add(record)
        try? await interactions.record(
            InteractionRecord(kind: .favorite, subject: record.title,
                              category: record.category)
        )
        return true
    }

    func remove(id: String) async throws {
        try await store.remove(id: id)
    }
}

extension FavoriteRecord {
    init(media: SpaceMedia, category: String) {
        self.init(
            id: media.id,
            title: media.title,
            subtitle: media.center,
            imageURL: media.thumbnailURL ?? media.hiResURL,
            category: category,
            kind: media.mediaType == .video ? .video : .image,
            dateAdded: .now
        )
    }
}
