import Foundation

enum MediaType: String, Sendable, Codable, CaseIterable {
    case image
    case video
    case audio
}

/// Provider-agnostic media asset. Every source (NASA Image Library, APOD,
/// Mars rovers, EPIC — and future ESA/SpaceX plugins) maps into this.
struct SpaceMedia: Sendable, Identifiable, Hashable, Codable {
    let id: String
    let title: String
    let description: String?
    let mediaType: MediaType
    let dateCreated: Date?
    let keywords: [String]
    let center: String?
    let thumbnailURL: URL?
    /// High-resolution asset; may be hydrated later via a task group pass.
    var hiResURL: URL?
    let providerID: String

    var bestImageURL: URL? { hiResURL ?? thumbnailURL }
}

/// One page of search or browse results.
struct MediaPage: Sendable {
    let items: [SpaceMedia]
    let totalHits: Int
    let page: Int

    var hasMore: Bool { !items.isEmpty && items.count * page < totalHits }

    static let empty = MediaPage(items: [], totalHits: 0, page: 1)
}
