import Foundation

/// Mission Explorer: resolves a mission (curated catalog first, generic
/// fallback otherwise) and provides the parallel content operations its
/// view model launches with `async let`.
struct MissionExplorerUseCase: Sendable {
    private let nasa: NASAProvider
    private let wikipedia: WikipediaService
    private let interactions: any InteractionRecording

    init(nasa: NASAProvider, wikipedia: WikipediaService,
         interactions: any InteractionRecording) {
        self.nasa = nasa
        self.wikipedia = wikipedia
        self.interactions = interactions
    }

    func resolve(_ query: String) -> Mission {
        MissionCatalog.lookup(query) ?? .generic(named: query)
    }

    func images(for mission: Mission) async throws -> [SpaceMedia] {
        try await nasa.imageLibrary
            .search(query: mission.name, mediaType: .image, page: 1)
            .items
    }

    func videos(for mission: Mission) async throws -> [SpaceMedia] {
        try await nasa.imageLibrary
            .search(query: mission.name, mediaType: .video, page: 1)
            .items
    }

    /// Article-style overview from Wikipedia.
    func article(for mission: Mission) async throws -> WikipediaSummary {
        try await wikipedia.summary(forTitle: mission.name)
    }

    func relatedMissions(for mission: Mission) -> [Mission] {
        MissionCatalog.related(to: mission)
    }

    func recordVisit(to mission: Mission) async {
        try? await interactions.record(
            InteractionRecord(kind: .view, subject: mission.name,
                              category: mission.program)
        )
    }
}
