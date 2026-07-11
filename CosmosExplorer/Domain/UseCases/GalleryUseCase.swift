import Foundation

enum GalleryCategory: String, CaseIterable, Identifiable, Sendable {
    case apod = "Picture of the Day"
    case marsRover = "Mars Rover"
    case jamesWebb = "James Webb"
    case hubble = "Hubble"
    case earth = "Earth"
    case moon = "Moon"

    var id: String { rawValue }

    var systemImage: String {
        switch self {
        case .apod: "sparkles"
        case .marsRover: "car.fill"
        case .jamesWebb: "hexagon.fill"
        case .hubble: "binoculars.fill"
        case .earth: "globe.americas.fill"
        case .moon: "moon.stars.fill"
        }
    }
}

/// Paged browsing for every gallery category, normalized to `SpaceMedia`.
/// Infinite scroll keeps requesting the next page until a source is
/// exhausted; results are hydrated by `MediaHydrationUseCase`.
struct GalleryUseCase: Sendable {
    private let nasa: NASAProvider
    private let hydration: MediaHydrationUseCase

    init(nasa: NASAProvider, hydration: MediaHydrationUseCase) {
        self.nasa = nasa
        self.hydration = hydration
    }

    func page(for category: GalleryCategory, page: Int) async throws -> MediaPage {
        switch category {
        case .apod:
            let entries = try await nasa.apod.random(count: 20)
            let items = entries.map(\.asSpaceMedia)
            // Random endpoint has no cursor; treat every page as full.
            return MediaPage(items: items, totalHits: .max, page: page)

        case .marsRover:
            let photos = try await nasa.marsRover.photos(rover: .curiosity, sol: 1000, page: page)
            return MediaPage(items: photos.map(\.asSpaceMedia),
                             totalHits: photos.isEmpty ? 0 : .max,
                             page: page)

        case .jamesWebb:
            let result = try await nasa.imageLibrary
                .search(query: "James Webb Space Telescope", mediaType: .image, page: page)
            return await hydrated(result)

        case .hubble:
            let result = try await nasa.imageLibrary
                .search(query: "Hubble Space Telescope", mediaType: .image, page: page)
            return await hydrated(result)

        case .earth:
            if page == 1 {
                let images = try await nasa.epic.latestImages()
                return MediaPage(items: images.map(\.asSpaceMedia),
                                 totalHits: images.count, page: 1)
            }
            let result = try await nasa.imageLibrary
                .search(query: "Earth from space", mediaType: .image, page: page - 1)
            return await hydrated(result)

        case .moon:
            let result = try await nasa.imageLibrary
                .search(query: "Moon lunar surface", mediaType: .image, page: page)
            return await hydrated(result)
        }
    }

    private func hydrated(_ page: MediaPage) async -> MediaPage {
        let items = await hydration.hydrate(page.items)
        return MediaPage(items: items, totalHits: page.totalHits, page: page.page)
    }
}
