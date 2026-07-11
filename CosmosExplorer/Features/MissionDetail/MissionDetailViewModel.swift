import Foundation
import Observation

/// Mission Explorer: curated mission data renders instantly; imagery,
/// footage, and the article load in parallel with `async let`.
@MainActor
@Observable
final class MissionDetailViewModel {
    let mission: Mission

    private(set) var images: LoadState<[SpaceMedia]> = .idle
    private(set) var videos: LoadState<[SpaceMedia]> = .idle
    private(set) var article: LoadState<WikipediaSummary> = .idle
    private(set) var relatedMissions: [Mission] = []
    private(set) var isFavorite = false

    private let useCase: MissionExplorerUseCase
    private let favorites: FavoritesUseCase

    init(mission: Mission, container: AppContainer) {
        self.mission = mission
        self.useCase = container.missionUseCase
        self.favorites = container.favoritesUseCase
    }

    func load() async {
        guard case .idle = images else { return }

        images = .loading
        videos = .loading
        article = .loading
        relatedMissions = useCase.relatedMissions(for: mission)

        await useCase.recordVisit(to: mission)
        isFavorite = await favorites.isFavorite(id: "mission-\(mission.id)")

        async let imagesLoad: Void = loadImages()
        async let videosLoad: Void = loadVideos()
        async let articleLoad: Void = loadArticle()
        _ = await (imagesLoad, videosLoad, articleLoad)
    }

    func toggleFavorite() async {
        let record = FavoriteRecord(
            id: "mission-\(mission.id)",
            title: mission.name,
            subtitle: mission.program,
            imageURL: images.value?.first?.thumbnailURL,
            category: mission.program,
            kind: .mission,
            dateAdded: .now
        )
        isFavorite = (try? await favorites.toggle(record)) ?? isFavorite
    }

    private func loadImages() async {
        do {
            images = .loaded(try await useCase.images(for: mission))
        } catch is CancellationError {
        } catch {
            images = .failed(error.localizedDescription)
        }
    }

    private func loadVideos() async {
        do {
            videos = .loaded(try await useCase.videos(for: mission))
        } catch is CancellationError {
        } catch {
            videos = .failed(error.localizedDescription)
        }
    }

    private func loadArticle() async {
        do {
            article = .loaded(try await useCase.article(for: mission))
        } catch is CancellationError {
        } catch {
            article = .failed(error.localizedDescription)
        }
    }
}
