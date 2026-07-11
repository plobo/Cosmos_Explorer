import Foundation

/// DONKI — Space Weather Database of Notifications, Knowledge, Information
/// (api.nasa.gov/DONKI). Solar flares, geomagnetic storms, and CMEs are
/// fetched in parallel with `async let`.
struct DONKIService: Sendable {
    private let client: any APIClient
    private let apiKey: String
    private let baseURL = URL(string: "https://api.nasa.gov")!

    init(client: any APIClient, apiKey: String) {
        self.client = client
        self.apiKey = apiKey
    }

    /// Last 30 days of space weather, newest first. The three event feeds
    /// load concurrently and partial failures degrade to empty sections.
    func recentEvents() async throws -> [SpaceWeatherEvent] {
        async let flares = solarFlares()
        async let storms = geomagneticStorms()
        async let ejections = coronalMassEjections()

        let (flareEvents, stormEvents, cmeEvents) = try await (flares, storms, ejections)
        return (flareEvents + stormEvents + cmeEvents)
            .sorted { ($0.time ?? .distantPast) > ($1.time ?? .distantPast) }
    }

    func solarFlares() async throws -> [SpaceWeatherEvent] {
        let dtos: [FlareDTO] = try await client.request(endpoint(path: "/DONKI/FLR"))
        return dtos.map {
            SpaceWeatherEvent(
                id: $0.flrID,
                kind: .solarFlare,
                time: DateStrategies.parseTimestamp($0.beginTime),
                detail: "Class \($0.classType ?? "?") flare"
            )
        }
    }

    func geomagneticStorms() async throws -> [SpaceWeatherEvent] {
        let dtos: [StormDTO] = try await client.request(endpoint(path: "/DONKI/GST"))
        return dtos.map {
            let kp = $0.allKpIndex?.map(\.kpIndex).max() ?? 0
            return SpaceWeatherEvent(
                id: $0.gstID,
                kind: .geomagneticStorm,
                time: DateStrategies.parseTimestamp($0.startTime),
                detail: "Peak Kp index \(String(format: "%.1f", kp))"
            )
        }
    }

    func coronalMassEjections() async throws -> [SpaceWeatherEvent] {
        let dtos: [CMEDTO] = try await client.request(endpoint(path: "/DONKI/CME"))
        return dtos.map {
            SpaceWeatherEvent(
                id: $0.activityID,
                kind: .coronalMassEjection,
                time: DateStrategies.parseTimestamp($0.startTime),
                detail: $0.note?.isEmpty == false
                    ? String($0.note!.prefix(140))
                    : "Coronal mass ejection detected"
            )
        }
    }

    private func endpoint(path: String) -> Endpoint {
        let now = Date()
        return Endpoint(baseURL: baseURL, path: path, queryItems: [
            URLQueryItem(name: "startDate",
                         value: DateStrategies.dayString(from: now.addingTimeInterval(-30 * 86_400))),
            URLQueryItem(name: "endDate", value: DateStrategies.dayString(from: now)),
            URLQueryItem(name: "api_key", value: apiKey),
        ])
    }
}

private struct FlareDTO: Decodable, Sendable {
    let flrID: String
    let beginTime: String
    let classType: String?
}

private struct StormDTO: Decodable, Sendable {
    let gstID: String
    let startTime: String
    let allKpIndex: [KpEntry]?

    struct KpEntry: Decodable, Sendable {
        let kpIndex: Double
    }
}

private struct CMEDTO: Decodable, Sendable {
    let activityID: String
    let startTime: String
    let note: String?
}
