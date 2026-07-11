import Foundation

/// Plugin architecture: a `DataProvider` is a self-contained data source
/// module (NASA today; ESA, SpaceX, or NOAA tomorrow). Providers advertise
/// capabilities by conforming to capability protocols; the core app only
/// talks to those protocols, so adding a provider touches zero core code.

protocol DataProvider: Sendable {
    var id: String { get }
    var displayName: String { get }
}

/// Capability: full-text media search.
protocol MediaSearching: Sendable {
    func searchMedia(query: String, mediaType: MediaType?, page: Int) async throws -> MediaPage
}

/// Capability: daily/featured editorial content.
protocol FeaturedContentProviding: Sendable {
    func featuredMedia(count: Int) async throws -> [SpaceMedia]
}

/// Registry of installed provider plugins.
struct ProviderRegistry: Sendable {
    let providers: [any DataProvider]

    init(providers: [any DataProvider]) {
        self.providers = providers
    }

    /// All providers supporting a given capability.
    func capability<T>(_ type: T.Type) -> [T] {
        providers.compactMap { $0 as? T }
    }

    func provider(id: String) -> (any DataProvider)? {
        providers.first { $0.id == id }
    }
}
