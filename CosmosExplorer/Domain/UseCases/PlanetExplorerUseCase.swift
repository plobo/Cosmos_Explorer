import Foundation

/// Concurrency Scenario 1: the Planet Explorer view model launches these
/// operations with `async let` so images, videos, rover photos, Earth
/// observatory imagery, and the Wikipedia summary all load independently.
struct PlanetExplorerUseCase: Sendable {
    private let nasa: NASAProvider
    private let wikipedia: WikipediaService
    private let interactions: any InteractionRecording

    init(nasa: NASAProvider, wikipedia: WikipediaService,
         interactions: any InteractionRecording) {
        self.nasa = nasa
        self.wikipedia = wikipedia
        self.interactions = interactions
    }

    func overview(for planet: Planet) async throws -> WikipediaSummary {
        try await wikipedia.summary(forTitle: planet.wikipediaTitle)
    }

    func images(for planet: Planet) async throws -> [SpaceMedia] {
        try await nasa.imageLibrary
            .search(query: planet.displayName, mediaType: .image, page: 1)
            .items
    }

    func videos(for planet: Planet) async throws -> [SpaceMedia] {
        try await nasa.imageLibrary
            .search(query: planet.displayName, mediaType: .video, page: 1)
            .items
    }

    /// Mars only — latest Perseverance shots.
    func roverPhotos(for planet: Planet) async throws -> [RoverPhoto] {
        guard planet == .mars else { return [] }
        return try await Array(nasa.marsRover.latestPhotos(rover: .perseverance).prefix(20))
    }

    /// Earth observatory (EPIC) imagery — relevant for Earth and Moon
    /// (EPIC occasionally catches lunar transits).
    func earthImages(for planet: Planet) async throws -> [EarthImage] {
        guard planet == .earth || planet == .moon else { return [] }
        return try await nasa.epic.latestImages()
    }

    func recordVisit(to planet: Planet) async {
        try? await interactions.record(
            InteractionRecord(kind: .view, subject: planet.displayName,
                              category: planet.displayName)
        )
    }
}
