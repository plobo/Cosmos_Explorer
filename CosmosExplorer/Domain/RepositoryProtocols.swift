import Foundation

/// Persistence boundaries the Domain layer depends on. Implemented by the
/// Data layer (Core Data) and by in-memory mocks in tests.

protocol FavoritesStoring: Sendable {
    func favorites() async throws -> [FavoriteRecord]
    func isFavorite(id: String) async -> Bool
    func add(_ record: FavoriteRecord) async throws
    func remove(id: String) async throws
}

protocol InteractionRecording: Sendable {
    func record(_ event: InteractionRecord) async throws
    func events(since: Date?) async throws -> [InteractionRecord]
    func recordViewed(_ item: RecentItemRecord) async throws
    func recentlyViewed(limit: Int) async throws -> [RecentItemRecord]
}
