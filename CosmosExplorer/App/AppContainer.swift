import Foundation

/// Composition root. Every dependency is constructed once here and
/// injected down — no singletons in the feature layer, so tests can build
/// a container over in-memory storage and mock transports.
@MainActor
final class AppContainer {
    // Infrastructure
    let persistence: PersistenceController
    let apiClient: HTTPClient

    // Provider plugins
    let nasa: NASAProvider
    let wikipedia: WikipediaService
    let registry: ProviderRegistry

    // Repositories
    let favoritesRepository: any FavoritesStoring
    let interactionRepository: any InteractionRecording

    // Use cases
    let searchUseCase: UniversalSearchUseCase
    let hydrationUseCase: MediaHydrationUseCase
    let planetUseCase: PlanetExplorerUseCase
    let missionUseCase: MissionExplorerUseCase
    let galleryUseCase: GalleryUseCase
    let favoritesUseCase: FavoritesUseCase

    // ML
    let insightsEngine: InsightsEngine
    let imageAnalysis: ImageAnalysisService

    init(inMemory: Bool = false,
         transport: any NetworkTransport = URLSession.shared,
         retryPolicy: RetryPolicy = .standard) {
        persistence = PersistenceController(inMemory: inMemory)
        apiClient = HTTPClient(transport: transport, retryPolicy: retryPolicy)

        let apiKey = AppConfig.shared.nasaAPIKey
        nasa = NASAProvider(client: apiClient, apiKey: apiKey)
        wikipedia = WikipediaService(client: apiClient)
        // The plugin registry: add an ESA/SpaceX provider here and every
        // capability-driven feature (search, featured) picks it up.
        registry = ProviderRegistry(providers: [nasa])

        favoritesRepository = CoreDataFavoritesRepository(persistence: persistence)
        interactionRepository = CoreDataInteractionRepository(persistence: persistence)

        searchUseCase = UniversalSearchUseCase(registry: registry,
                                               interactions: interactionRepository)
        hydrationUseCase = MediaHydrationUseCase(imageLibrary: nasa.imageLibrary)
        planetUseCase = PlanetExplorerUseCase(nasa: nasa, wikipedia: wikipedia,
                                              interactions: interactionRepository)
        missionUseCase = MissionExplorerUseCase(nasa: nasa, wikipedia: wikipedia,
                                                interactions: interactionRepository)
        galleryUseCase = GalleryUseCase(nasa: nasa, hydration: hydrationUseCase)
        favoritesUseCase = FavoritesUseCase(store: favoritesRepository,
                                            interactions: interactionRepository)

        insightsEngine = InsightsEngine(interactions: interactionRepository)
        imageAnalysis = ImageAnalysisService()
    }
}
