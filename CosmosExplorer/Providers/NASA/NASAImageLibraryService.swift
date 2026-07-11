import Foundation

/// NASA Image & Video Library (images-api.nasa.gov) — the primary search
/// API. No API key required.
struct NASAImageLibraryService: Sendable {
    static let pageSize = 50

    private let client: any APIClient
    private let baseURL = URL(string: "https://images-api.nasa.gov")!

    init(client: any APIClient) {
        self.client = client
    }

    func search(query: String, mediaType: MediaType?, page: Int) async throws -> MediaPage {
        var queryItems = [
            URLQueryItem(name: "q", value: query),
            URLQueryItem(name: "page", value: String(page)),
            URLQueryItem(name: "page_size", value: String(Self.pageSize)),
        ]
        if let mediaType {
            queryItems.append(URLQueryItem(name: "media_type", value: mediaType.rawValue))
        } else {
            queryItems.append(URLQueryItem(name: "media_type", value: "image,video"))
        }

        let endpoint = Endpoint(baseURL: baseURL, path: "/search", queryItems: queryItems)
        let response: SearchResponse = try await client.request(endpoint)

        let items = response.collection.items.compactMap { $0.toSpaceMedia() }
        return MediaPage(
            items: items,
            totalHits: response.collection.metadata?.totalHits ?? items.count,
            page: page
        )
    }

    /// Asset manifest lookup — returns all rendition URLs for a media ID,
    /// largest first. Used by the task-group hydration pass.
    func assetURLs(for nasaID: String) async throws -> [URL] {
        let endpoint = Endpoint(baseURL: baseURL, path: "/asset/\(nasaID)")
        let response: AssetResponse = try await client.request(endpoint)
        let urls = response.collection.items.compactMap {
            URL(string: $0.href.replacingOccurrences(of: "http://", with: "https://"))
        }
        // Prefer large > medium > orig; drop metadata/audio sidecars.
        let ranked: [(String, Int)] = [("~large", 0), ("~medium", 1), ("~orig", 2), ("~small", 3)]
        return urls
            .filter { url in
                let path = url.absoluteString.lowercased()
                return path.hasSuffix(".jpg") || path.hasSuffix(".png") || path.hasSuffix(".jpeg")
            }
            .sorted { lhs, rhs in
                func rank(_ url: URL) -> Int {
                    ranked.first { url.absoluteString.contains($0.0) }?.1 ?? 4
                }
                return rank(lhs) < rank(rhs)
            }
    }

    /// Best high-resolution rendition, or nil when unavailable.
    func hiResURL(for nasaID: String) async throws -> URL? {
        try await assetURLs(for: nasaID).first
    }

    /// Direct-streamable MP4 rendition for a video asset. Prefers ~medium
    /// (streams smoothly) over ~small, with originals as a last resort.
    func videoURL(for nasaID: String) async throws -> URL? {
        let endpoint = Endpoint(baseURL: baseURL, path: "/asset/\(nasaID)")
        let response: AssetResponse = try await client.request(endpoint)
        let mp4s = response.collection.items
            .compactMap {
                URL(string: $0.href.replacingOccurrences(of: "http://", with: "https://"))
            }
            .filter { $0.absoluteString.lowercased().hasSuffix(".mp4") }

        let ranked: [(String, Int)] = [("~medium", 0), ("~small", 1), ("~mobile", 2),
                                       ("~orig", 3), ("~large", 4), ("~preview", 5)]
        func rank(_ url: URL) -> Int {
            ranked.first { url.absoluteString.contains($0.0) }?.1 ?? 6
        }
        return mp4s.sorted { rank($0) < rank($1) }.first
    }
}

// MARK: - DTOs

private struct SearchResponse: Decodable, Sendable {
    let collection: Collection

    struct Collection: Decodable, Sendable {
        let items: [Item]
        let metadata: Metadata?
    }

    struct Metadata: Decodable, Sendable {
        let totalHits: Int

        enum CodingKeys: String, CodingKey {
            case totalHits = "total_hits"
        }
    }

    struct Item: Decodable, Sendable {
        let data: [ItemData]
        let links: [Link]?

        func toSpaceMedia() -> SpaceMedia? {
            guard let data = data.first else { return nil }
            guard let mediaType = MediaType(rawValue: data.mediaType) else { return nil }
            let thumbnail = links?
                .first { $0.rel == "preview" }
                .flatMap { URL(string: $0.href.replacingOccurrences(of: "http://", with: "https://")) }
            return SpaceMedia(
                id: data.nasaID,
                title: data.title ?? "Untitled",
                description: data.description,
                mediaType: mediaType,
                dateCreated: data.dateCreated.flatMap(DateStrategies.parseTimestamp),
                keywords: data.keywords ?? [],
                center: data.center,
                thumbnailURL: thumbnail,
                hiResURL: nil,
                providerID: "nasa"
            )
        }
    }

    struct ItemData: Decodable, Sendable {
        let nasaID: String
        let title: String?
        let description: String?
        let mediaType: String
        let dateCreated: String?
        let keywords: [String]?
        let center: String?

        enum CodingKeys: String, CodingKey {
            case nasaID = "nasa_id"
            case title, description
            case mediaType = "media_type"
            case dateCreated = "date_created"
            case keywords, center
        }
    }

    struct Link: Decodable, Sendable {
        let href: String
        let rel: String?
    }
}

private struct AssetResponse: Decodable, Sendable {
    let collection: Collection

    struct Collection: Decodable, Sendable {
        let items: [Item]
    }

    struct Item: Decodable, Sendable {
        let href: String
    }
}
