import Foundation

/// What the user is probably looking for. Drives which explorer a search
/// result opens and how interactions are categorized for insights.
enum SearchIntent: Sendable, Hashable {
    case planet(Planet)
    case mission(Mission)
    case rover(RoverName)
    case telescope(String)
    case general(String)

    /// Category label persisted with interaction events and favorites.
    var category: String {
        switch self {
        case .planet(let planet): planet.displayName
        case .mission(let mission): mission.program
        case .rover: "Mars"
        case .telescope(let name): name
        case .general: "Space"
        }
    }

    var headline: String {
        switch self {
        case .planet(let planet): "Planet · \(planet.displayName)"
        case .mission(let mission): "Mission · \(mission.name)"
        case .rover(let rover): "Mars Rover · \(rover.displayName)"
        case .telescope(let name): "Observatory · \(name)"
        case .general(let query): "Search · \(query)"
        }
    }
}

/// Local heuristic classifier. Deliberately not ML: it is deterministic,
/// testable, and instant — the ML story lives in the insights engines.
struct SearchIntentClassifier: Sendable {
    private static let telescopes = ["hubble", "james webb", "webb", "jwst", "chandra", "spitzer", "kepler"]

    func classify(_ query: String) -> SearchIntent {
        let normalized = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !normalized.isEmpty else { return .general(query) }

        if let planet = Planet.named(normalized) {
            return .planet(planet)
        }
        if let rover = RoverName.named(normalized) {
            return .rover(rover)
        }
        if let telescope = Self.telescopes.first(where: { normalized.contains($0) }) {
            return .telescope(telescope == "jwst" || telescope == "webb"
                              ? "James Webb" : telescope.capitalized)
        }
        if let mission = MissionCatalog.lookup(normalized) {
            return .mission(mission)
        }
        // Program-style queries ("apollo 12") resolve to a generic mission.
        let missionPrefixes = ["apollo", "artemis", "voyager", "gemini", "mercury-", "skylab", "shuttle", "sts-"]
        if missionPrefixes.contains(where: { normalized.hasPrefix($0) }) {
            return .mission(.generic(named: query.trimmingCharacters(in: .whitespaces).capitalized))
        }
        return .general(query)
    }
}
