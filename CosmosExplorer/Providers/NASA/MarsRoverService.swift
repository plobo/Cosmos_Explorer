import Foundation

/// Mars Rover Photos API (api.nasa.gov/mars-photos).
struct MarsRoverService: Sendable {
    private let client: any APIClient
    private let apiKey: String
    private let baseURL = URL(string: "https://api.nasa.gov")!

    init(client: any APIClient, apiKey: String) {
        self.client = client
        self.apiKey = apiKey
    }

    func photos(rover: RoverName, sol: Int, page: Int) async throws -> [RoverPhoto] {
        let endpoint = Endpoint(
            baseURL: baseURL,
            path: "/mars-photos/api/v1/rovers/\(rover.rawValue)/photos",
            queryItems: [
                URLQueryItem(name: "sol", value: String(sol)),
                URLQueryItem(name: "page", value: String(page)),
                URLQueryItem(name: "api_key", value: apiKey),
            ]
        )
        let response: PhotosResponse = try await client.request(endpoint)
        return response.photos.map { $0.toRoverPhoto() }
    }

    func latestPhotos(rover: RoverName) async throws -> [RoverPhoto] {
        let endpoint = Endpoint(
            baseURL: baseURL,
            path: "/mars-photos/api/v1/rovers/\(rover.rawValue)/latest_photos",
            queryItems: [URLQueryItem(name: "api_key", value: apiKey)]
        )
        let response: LatestPhotosResponse = try await client.request(endpoint)
        return response.latestPhotos.map { $0.toRoverPhoto() }
    }
}

private struct PhotosResponse: Decodable, Sendable {
    let photos: [PhotoDTO]
}

private struct LatestPhotosResponse: Decodable, Sendable {
    let latestPhotos: [PhotoDTO]

    enum CodingKeys: String, CodingKey {
        case latestPhotos = "latest_photos"
    }
}

private struct PhotoDTO: Decodable, Sendable {
    let id: Int
    let sol: Int
    let imgSrc: String
    let earthDate: String
    let camera: Camera
    let rover: Rover

    enum CodingKeys: String, CodingKey {
        case id, sol, camera, rover
        case imgSrc = "img_src"
        case earthDate = "earth_date"
    }

    struct Camera: Decodable, Sendable {
        let fullName: String

        enum CodingKeys: String, CodingKey {
            case fullName = "full_name"
        }
    }

    struct Rover: Decodable, Sendable {
        let name: String
    }

    func toRoverPhoto() -> RoverPhoto {
        RoverPhoto(
            id: id,
            imageURL: URL(string: imgSrc.replacingOccurrences(of: "http://", with: "https://")),
            earthDate: earthDate,
            sol: sol,
            camera: camera.fullName,
            rover: rover.name
        )
    }
}

extension RoverPhoto {
    var asSpaceMedia: SpaceMedia {
        SpaceMedia(
            id: "rover-\(id)",
            title: "\(rover) · Sol \(sol)",
            description: "\(camera) — captured \(earthDate)",
            mediaType: .image,
            dateCreated: DateStrategies.parseDay(earthDate),
            keywords: ["Mars", rover, camera],
            center: "JPL",
            thumbnailURL: imageURL,
            hiResURL: imageURL,
            providerID: "nasa"
        )
    }
}
