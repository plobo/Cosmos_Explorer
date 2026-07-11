import Foundation
import Observation

/// Concurrency Scenario 1 in action: five content sections launch together
/// with `async let` and each paints as soon as its own request completes.
@MainActor
@Observable
final class PlanetDetailViewModel {
    let planet: Planet

    private(set) var overview: LoadState<WikipediaSummary> = .idle
    private(set) var images: LoadState<[SpaceMedia]> = .idle
    private(set) var videos: LoadState<[SpaceMedia]> = .idle
    private(set) var roverPhotos: LoadState<[RoverPhoto]> = .idle
    private(set) var earthImages: LoadState<[EarthImage]> = .idle

    private let useCase: PlanetExplorerUseCase
    private let favorites: FavoritesUseCase
    private(set) var isFavorite = false

    init(planet: Planet, container: AppContainer) {
        self.planet = planet
        self.useCase = container.planetUseCase
        self.favorites = container.favoritesUseCase
    }

    func load() async {
        guard case .idle = overview else { return }

        overview = .loading
        images = .loading
        videos = .loading
        roverPhotos = planet == .mars ? .loading : .idle
        earthImages = (planet == .earth || planet == .moon) ? .loading : .idle

        await useCase.recordVisit(to: planet)
        isFavorite = await favorites.isFavorite(id: "planet-\(planet.id)")

        // Everything loads independently — one slow or failing API never
        // blocks the others.
        async let overviewLoad: Void = loadOverview()
        async let imagesLoad: Void = loadImages()
        async let videosLoad: Void = loadVideos()
        async let roverLoad: Void = loadRoverPhotos()
        async let earthLoad: Void = loadEarthImages()
        _ = await (overviewLoad, imagesLoad, videosLoad, roverLoad, earthLoad)
    }

    func toggleFavorite() async {
        let record = FavoriteRecord(
            id: "planet-\(planet.id)",
            title: planet.displayName,
            subtitle: "Planet",
            imageURL: overview.value?.thumbnailURL,
            category: planet.displayName,
            kind: .planet,
            dateAdded: .now
        )
        isFavorite = (try? await favorites.toggle(record)) ?? isFavorite
    }

    private func loadOverview() async {
        do {
            overview = .loaded(try await useCase.overview(for: planet))
        } catch is CancellationError {
        } catch {
            overview = .failed(error.localizedDescription)
        }
    }

    private func loadImages() async {
        do {
            images = .loaded(try await useCase.images(for: planet))
        } catch is CancellationError {
        } catch {
            images = .failed(error.localizedDescription)
        }
    }

    private func loadVideos() async {
        do {
            videos = .loaded(try await useCase.videos(for: planet))
        } catch is CancellationError {
        } catch {
            videos = .failed(error.localizedDescription)
        }
    }

    private func loadRoverPhotos() async {
        guard planet == .mars else { return }
        do {
            roverPhotos = .loaded(try await useCase.roverPhotos(for: planet))
        } catch is CancellationError {
        } catch {
            roverPhotos = .failed(error.localizedDescription)
        }
    }

    private func loadEarthImages() async {
        guard planet == .earth || planet == .moon else { return }
        do {
            earthImages = .loaded(try await useCase.earthImages(for: planet))
        } catch is CancellationError {
        } catch {
            earthImages = .failed(error.localizedDescription)
        }
    }
}
