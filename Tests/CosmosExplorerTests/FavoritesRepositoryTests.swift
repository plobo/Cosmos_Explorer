import Foundation
import Testing
@testable import CosmosExplorer

@Suite("Core Data favorites repository", .serialized)
struct FavoritesRepositoryTests {
    private func makeRepository() -> CoreDataFavoritesRepository {
        CoreDataFavoritesRepository(persistence: PersistenceController(inMemory: true))
    }

    private func sampleRecord(id: String = "test-1") -> FavoriteRecord {
        FavoriteRecord(
            id: id,
            title: "Mars Dunes",
            subtitle: "JPL",
            imageURL: URL(string: "https://example.com/mars.jpg"),
            category: "Mars",
            kind: .image,
            dateAdded: .now
        )
    }

    @Test("Add then fetch round-trips the record")
    func addAndFetch() async throws {
        let repository = makeRepository()
        try await repository.add(sampleRecord())

        let favorites = try await repository.favorites()
        #expect(favorites.count == 1)
        #expect(favorites.first?.id == "test-1")
        #expect(favorites.first?.category == "Mars")
        #expect(favorites.first?.kind == .image)
    }

    @Test("isFavorite reflects membership")
    func membership() async throws {
        let repository = makeRepository()
        #expect(await repository.isFavorite(id: "test-1") == false)

        try await repository.add(sampleRecord())
        #expect(await repository.isFavorite(id: "test-1") == true)
    }

    @Test("Remove deletes the record")
    func remove() async throws {
        let repository = makeRepository()
        try await repository.add(sampleRecord())
        try await repository.remove(id: "test-1")

        #expect(try await repository.favorites().isEmpty)
        #expect(await repository.isFavorite(id: "test-1") == false)
    }

    @Test("FavoritesUseCase toggle records an interaction for insights")
    func toggleRecordsInteraction() async throws {
        let repository = makeRepository()
        let interactions = InMemoryInteractionStore()
        let useCase = FavoritesUseCase(store: repository, interactions: interactions)

        let added = try await useCase.toggle(sampleRecord())
        #expect(added == true)

        let events = try await interactions.events(since: nil)
        #expect(events.count == 1)
        #expect(events.first?.kind == .favorite)
        #expect(events.first?.category == "Mars")

        let removed = try await useCase.toggle(sampleRecord())
        #expect(removed == false)
        #expect(try await repository.favorites().isEmpty)
    }
}
