import Foundation

/// EPIC — full-disk Earth imagery from the DSCOVR satellite
/// (api.nasa.gov/EPIC).
struct EPICService: Sendable {
    private let client: any APIClient
    private let apiKey: String
    private let baseURL = URL(string: "https://api.nasa.gov")!

    init(client: any APIClient, apiKey: String) {
        self.client = client
        self.apiKey = apiKey
    }

    func latestImages() async throws -> [EarthImage] {
        let endpoint = Endpoint(
            baseURL: baseURL,
            path: "/EPIC/api/natural/images",
            queryItems: [URLQueryItem(name: "api_key", value: apiKey)]
        )
        let dtos: [EpicDTO] = try await client.request(endpoint)
        return dtos.map { $0.toEarthImage(apiKey: apiKey) }
    }
}

private struct EpicDTO: Decodable, Sendable {
    let identifier: String
    let image: String
    let caption: String
    let date: String

    func toEarthImage(apiKey: String) -> EarthImage {
        // "2015-10-31 00:36:33" → archive path /2015/10/31/png/<image>.png
        var imageURL: URL?
        let dayPart = date.split(separator: " ").first.map(String.init) ?? date
        let parts = dayPart.split(separator: "-")
        if parts.count == 3 {
            var components = URLComponents(
                string: "https://api.nasa.gov/EPIC/archive/natural/\(parts[0])/\(parts[1])/\(parts[2])/png/\(image).png"
            )
            components?.queryItems = [URLQueryItem(name: "api_key", value: apiKey)]
            imageURL = components?.url
        }
        return EarthImage(
            id: identifier,
            caption: caption,
            date: DateStrategies.parseTimestamp(date),
            imageURL: imageURL
        )
    }
}

extension EarthImage {
    var asSpaceMedia: SpaceMedia {
        SpaceMedia(
            id: "epic-\(id)",
            title: "Earth · EPIC \(id)",
            description: caption,
            mediaType: .image,
            dateCreated: date,
            keywords: ["Earth", "EPIC", "DSCOVR"],
            center: "GSFC",
            thumbnailURL: imageURL,
            hiResURL: imageURL,
            providerID: "nasa"
        )
    }
}
