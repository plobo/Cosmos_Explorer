import Foundation

/// Near Earth Object Web Service — asteroid close approaches
/// (api.nasa.gov/neo/rest/v1).
struct NeoWsService: Sendable {
    private let client: any APIClient
    private let apiKey: String
    private let baseURL = URL(string: "https://api.nasa.gov")!

    init(client: any APIClient, apiKey: String) {
        self.client = client
        self.apiKey = apiKey
    }

    /// Close approaches for the coming week, nearest first.
    func upcomingApproaches() async throws -> [NearEarthObject] {
        let now = Date()
        let endpoint = Endpoint(
            baseURL: baseURL,
            path: "/neo/rest/v1/feed",
            queryItems: [
                URLQueryItem(name: "start_date", value: DateStrategies.dayString(from: now)),
                URLQueryItem(name: "end_date",
                             value: DateStrategies.dayString(from: now.addingTimeInterval(6 * 86_400))),
                URLQueryItem(name: "api_key", value: apiKey),
            ]
        )
        let response: FeedResponse = try await client.request(endpoint)
        return response.nearEarthObjects.values
            .flatMap { $0 }
            .compactMap { $0.toDomain() }
            .sorted { $0.missDistanceKilometers < $1.missDistanceKilometers }
    }
}

private struct FeedResponse: Decodable, Sendable {
    let nearEarthObjects: [String: [NeoDTO]]

    enum CodingKeys: String, CodingKey {
        case nearEarthObjects = "near_earth_objects"
    }
}

private struct NeoDTO: Decodable, Sendable {
    let id: String
    let name: String
    let isPotentiallyHazardousAsteroid: Bool
    let estimatedDiameter: EstimatedDiameter
    let closeApproachData: [CloseApproach]

    enum CodingKeys: String, CodingKey {
        case id, name
        case isPotentiallyHazardousAsteroid = "is_potentially_hazardous_asteroid"
        case estimatedDiameter = "estimated_diameter"
        case closeApproachData = "close_approach_data"
    }

    struct EstimatedDiameter: Decodable, Sendable {
        let meters: Range

        struct Range: Decodable, Sendable {
            let estimatedDiameterMin: Double
            let estimatedDiameterMax: Double

            enum CodingKeys: String, CodingKey {
                case estimatedDiameterMin = "estimated_diameter_min"
                case estimatedDiameterMax = "estimated_diameter_max"
            }
        }
    }

    struct CloseApproach: Decodable, Sendable {
        let closeApproachDate: String
        let relativeVelocity: Velocity
        let missDistance: MissDistance

        enum CodingKeys: String, CodingKey {
            case closeApproachDate = "close_approach_date"
            case relativeVelocity = "relative_velocity"
            case missDistance = "miss_distance"
        }

        struct Velocity: Decodable, Sendable {
            let kilometersPerSecond: String

            enum CodingKeys: String, CodingKey {
                case kilometersPerSecond = "kilometers_per_second"
            }
        }

        struct MissDistance: Decodable, Sendable {
            let kilometers: String
        }
    }

    func toDomain() -> NearEarthObject? {
        guard let approach = closeApproachData.first else { return nil }
        let diameter = (estimatedDiameter.meters.estimatedDiameterMin
                        + estimatedDiameter.meters.estimatedDiameterMax) / 2
        return NearEarthObject(
            id: id,
            name: name.trimmingCharacters(in: CharacterSet(charactersIn: "()")),
            estimatedDiameterMeters: diameter,
            isPotentiallyHazardous: isPotentiallyHazardousAsteroid,
            velocityKilometersPerSecond: Double(approach.relativeVelocity.kilometersPerSecond) ?? 0,
            missDistanceKilometers: Double(approach.missDistance.kilometers) ?? 0,
            closeApproach: approach.closeApproachDate
        )
    }
}
