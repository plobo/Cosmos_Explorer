import Foundation
import Observation

@MainActor
@Observable
final class FavoritesViewModel {
    private(set) var favorites: [FavoriteRecord] = []
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    var filter: FavoriteKind?

    var filtered: [FavoriteRecord] {
        guard let filter else { return favorites }
        return favorites.filter { $0.kind == filter }
    }

    private let useCase: FavoritesUseCase

    init(container: AppContainer) {
        self.useCase = container.favoritesUseCase
    }

    func load() async {
        isLoading = favorites.isEmpty
        do {
            favorites = try await useCase.favorites()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func remove(_ record: FavoriteRecord) async {
        try? await useCase.remove(id: record.id)
        favorites.removeAll { $0.id == record.id }
    }
}
