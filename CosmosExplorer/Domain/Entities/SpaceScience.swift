import Foundation

/// Asteroid close-approach data from NeoWs.
struct NearEarthObject: Sendable, Identifiable, Hashable {
    let id: String
    let name: String
    let estimatedDiameterMeters: Double
    let isPotentiallyHazardous: Bool
    let velocityKilometersPerSecond: Double
    let missDistanceKilometers: Double
    let closeApproach: String
}

/// Space weather event from DONKI (solar flares, geomagnetic storms, CMEs).
struct SpaceWeatherEvent: Sendable, Identifiable, Hashable {
    enum Kind: String, Sendable, CaseIterable {
        case solarFlare = "Solar Flare"
        case geomagneticStorm = "Geomagnetic Storm"
        case coronalMassEjection = "Coronal Mass Ejection"
    }

    let id: String
    let kind: Kind
    let time: Date?
    let detail: String
}

/// Astronomy Picture of the Day.
struct ApodEntry: Sendable, Identifiable, Hashable {
    var id: String { date }
    let date: String
    let title: String
    let explanation: String
    let mediaType: MediaType
    let url: URL?
    let hdURL: URL?
    let copyright: String?
}

/// EPIC full-disk Earth imagery.
struct EarthImage: Sendable, Identifiable, Hashable {
    let id: String
    let caption: String
    let date: Date?
    let imageURL: URL?
}

/// Wikipedia article summary used for planet and mission overviews.
struct WikipediaSummary: Sendable, Hashable {
    let title: String
    let extract: String
    let thumbnailURL: URL?
}
