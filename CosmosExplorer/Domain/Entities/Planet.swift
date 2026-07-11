import Foundation

/// Solar-system bodies the Planet Explorer understands. Static facts ship
/// with the app; live imagery and prose load from providers in parallel.
enum Planet: String, CaseIterable, Sendable, Codable, Identifiable, Hashable {
    case mercury, venus, earth, moon, mars, jupiter, saturn, uranus, neptune, pluto

    var id: String { rawValue }

    var displayName: String { rawValue.capitalized }

    var symbol: String {
        switch self {
        case .mercury: "circle.grid.cross"
        case .venus: "cloud.fill"
        case .earth: "globe.americas.fill"
        case .moon: "moon.fill"
        case .mars: "circle.fill"
        case .jupiter: "hurricane"
        case .saturn: "circles.hexagonpath"
        case .uranus: "snowflake"
        case .neptune: "wind"
        case .pluto: "sparkle"
        }
    }

    var facts: PlanetFacts {
        switch self {
        case .mercury:
            PlanetFacts(diameterKm: 4_879, distanceFromSunAU: 0.39, moons: 0,
                        dayLength: "59 Earth days", yearLength: "88 Earth days",
                        gravity: "3.7 m/s²")
        case .venus:
            PlanetFacts(diameterKm: 12_104, distanceFromSunAU: 0.72, moons: 0,
                        dayLength: "243 Earth days", yearLength: "225 Earth days",
                        gravity: "8.9 m/s²")
        case .earth:
            PlanetFacts(diameterKm: 12_742, distanceFromSunAU: 1.0, moons: 1,
                        dayLength: "24 hours", yearLength: "365.25 days",
                        gravity: "9.8 m/s²")
        case .moon:
            PlanetFacts(diameterKm: 3_474, distanceFromSunAU: 1.0, moons: 0,
                        dayLength: "29.5 Earth days", yearLength: "27.3 Earth days (orbit)",
                        gravity: "1.6 m/s²")
        case .mars:
            PlanetFacts(diameterKm: 6_779, distanceFromSunAU: 1.52, moons: 2,
                        dayLength: "24.6 hours", yearLength: "687 Earth days",
                        gravity: "3.7 m/s²")
        case .jupiter:
            PlanetFacts(diameterKm: 139_820, distanceFromSunAU: 5.2, moons: 95,
                        dayLength: "9.9 hours", yearLength: "11.9 Earth years",
                        gravity: "24.8 m/s²")
        case .saturn:
            PlanetFacts(diameterKm: 116_460, distanceFromSunAU: 9.5, moons: 146,
                        dayLength: "10.7 hours", yearLength: "29.4 Earth years",
                        gravity: "10.4 m/s²")
        case .uranus:
            PlanetFacts(diameterKm: 50_724, distanceFromSunAU: 19.8, moons: 28,
                        dayLength: "17.2 hours", yearLength: "84 Earth years",
                        gravity: "8.9 m/s²")
        case .neptune:
            PlanetFacts(diameterKm: 49_244, distanceFromSunAU: 30.1, moons: 16,
                        dayLength: "16.1 hours", yearLength: "165 Earth years",
                        gravity: "11.2 m/s²")
        case .pluto:
            PlanetFacts(diameterKm: 2_377, distanceFromSunAU: 39.5, moons: 5,
                        dayLength: "6.4 Earth days", yearLength: "248 Earth years",
                        gravity: "0.6 m/s²")
        }
    }

    /// Wikipedia article title for the summary API.
    var wikipediaTitle: String {
        switch self {
        case .mercury: "Mercury_(planet)"
        case .moon: "Moon"
        case .pluto: "Pluto"
        default: displayName
        }
    }

    static func named(_ query: String) -> Planet? {
        let normalized = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return Planet.allCases.first { $0.rawValue == normalized }
    }
}

struct PlanetFacts: Sendable, Hashable {
    let diameterKm: Int
    let distanceFromSunAU: Double
    let moons: Int
    let dayLength: String
    let yearLength: String
    let gravity: String
}
