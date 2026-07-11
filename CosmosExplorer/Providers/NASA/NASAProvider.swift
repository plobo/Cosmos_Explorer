import Foundation

/// The NASA plugin. Bundles all NASA services behind the generic
/// `DataProvider` capabilities; a future ESA/SpaceX provider would be a
/// sibling type registered alongside this one.
struct NASAProvider: DataProvider, MediaSearching, FeaturedContentProviding {
    let id = "nasa"
    let displayName = "NASA"

    let imageLibrary: NASAImageLibraryService
    let apod: APODService
    let marsRover: MarsRoverService
    let epic: EPICService
    let neoWs: NeoWsService
    let donki: DONKIService

    init(client: any APIClient, apiKey: String) {
        self.imageLibrary = NASAImageLibraryService(client: client)
        self.apod = APODService(client: client, apiKey: apiKey)
        self.marsRover = MarsRoverService(client: client, apiKey: apiKey)
        self.epic = EPICService(client: client, apiKey: apiKey)
        self.neoWs = NeoWsService(client: client, apiKey: apiKey)
        self.donki = DONKIService(client: client, apiKey: apiKey)
    }

    // MARK: MediaSearching

    func searchMedia(query: String, mediaType: MediaType?, page: Int) async throws -> MediaPage {
        try await imageLibrary.search(query: query, mediaType: mediaType, page: page)
    }

    // MARK: FeaturedContentProviding

    func featuredMedia(count: Int) async throws -> [SpaceMedia] {
        try await apod.random(count: count).map(\.asSpaceMedia)
    }
}
