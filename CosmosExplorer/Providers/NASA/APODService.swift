import Foundation

/// Astronomy Picture of the Day (api.nasa.gov/planetary/apod).
struct APODService: Sendable {
    private let client: any APIClient
    private let apiKey: String
    private let baseURL = URL(string: "https://api.nasa.gov")!

    init(client: any APIClient, apiKey: String) {
        self.client = client
        self.apiKey = apiKey
    }

    func today() async throws -> ApodEntry {
        let endpoint = Endpoint(baseURL: baseURL, path: "/planetary/apod", queryItems: [
            URLQueryItem(name: "api_key", value: apiKey),
            URLQueryItem(name: "thumbs", value: "true"),
        ])
        let dto: ApodDTO = try await client.request(endpoint)
        return dto.toEntry()
    }

    /// Random batch — used for the APOD gallery's infinite scroll.
    func random(count: Int) async throws -> [ApodEntry] {
        let endpoint = Endpoint(baseURL: baseURL, path: "/planetary/apod", queryItems: [
            URLQueryItem(name: "api_key", value: apiKey),
            URLQueryItem(name: "count", value: String(count)),
            URLQueryItem(name: "thumbs", value: "true"),
        ])
        let dtos: [ApodDTO] = try await client.request(endpoint)
        return dtos.map { $0.toEntry() }
    }
}

private struct ApodDTO: Decodable, Sendable {
    let date: String
    let title: String
    let explanation: String
    let mediaType: String
    let url: String?
    let hdurl: String?
    let thumbnailURL: String?
    let copyright: String?

    enum CodingKeys: String, CodingKey {
        case date, title, explanation, url, hdurl, copyright
        case mediaType = "media_type"
        case thumbnailURL = "thumbnail_url"
    }

    func toEntry() -> ApodEntry {
        let mediaType = MediaType(rawValue: self.mediaType) ?? .image
        let displayURL = mediaType == .video ? (thumbnailURL ?? url) : url
        return ApodEntry(
            date: date,
            title: title,
            explanation: explanation,
            mediaType: mediaType,
            url: displayURL.flatMap(URL.init(string:)),
            hdURL: (hdurl ?? displayURL).flatMap(URL.init(string:)),
            copyright: copyright
        )
    }
}

extension ApodEntry {
    /// Bridges APOD entries into the provider-agnostic media model.
    var asSpaceMedia: SpaceMedia {
        SpaceMedia(
            id: "apod-\(date)",
            title: title,
            description: explanation,
            mediaType: mediaType,
            dateCreated: DateStrategies.parseDay(date),
            keywords: ["APOD", "Astronomy Picture of the Day"],
            center: copyright,
            thumbnailURL: url,
            hiResURL: hdURL,
            providerID: "nasa"
        )
    }
}
