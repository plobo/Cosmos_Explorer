import Foundation

/// Wikipedia REST summary API — prose overviews for planets and missions.
struct WikipediaService: Sendable {
    private let client: any APIClient
    private let baseURL = URL(string: "https://en.wikipedia.org")!

    init(client: any APIClient) {
        self.client = client
    }

    func summary(forTitle title: String) async throws -> WikipediaSummary {
        let escaped = title.replacingOccurrences(of: " ", with: "_")
        let endpoint = Endpoint(baseURL: baseURL, path: "/api/rest_v1/page/summary/\(escaped)")
        let dto: SummaryDTO = try await client.request(endpoint)
        return WikipediaSummary(
            title: dto.title,
            extract: dto.extract,
            thumbnailURL: dto.thumbnail.flatMap { URL(string: $0.source) }
        )
    }
}

private struct SummaryDTO: Decodable, Sendable {
    let title: String
    let extract: String
    let thumbnail: Thumbnail?

    struct Thumbnail: Decodable, Sendable {
        let source: String
    }
}
