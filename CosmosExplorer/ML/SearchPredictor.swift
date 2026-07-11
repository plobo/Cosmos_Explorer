import Foundation

/// Predicts what the user will search for next from their history: a
/// term-association graph over the space domain plus frequency-ranked
/// prefix completion.
struct SearchPredictor: Sendable {
    private static let associations: [String: [String]] = [
        "mars": ["Curiosity", "Perseverance", "Ingenuity Helicopter", "Olympus Mons"],
        "curiosity": ["Perseverance", "Ingenuity Helicopter", "Gale Crater"],
        "perseverance": ["Ingenuity Helicopter", "Jezero Crater", "Curiosity"],
        "moon": ["Apollo 11", "Artemis I", "Lunar Gateway"],
        "apollo": ["Apollo 13", "Artemis I", "Saturn V"],
        "apollo 11": ["Apollo 13", "Neil Armstrong", "Saturn V"],
        "artemis": ["Artemis II", "Orion", "Space Launch System"],
        "hubble": ["James Webb", "Ultra Deep Field", "Eagle Nebula"],
        "james webb": ["Hubble", "Carina Nebula", "Deep Field"],
        "iss": ["Expedition 1", "Spacewalk", "Cupola"],
        "jupiter": ["Europa Clipper", "Juno", "Great Red Spot"],
        "saturn": ["Cassini", "Titan", "Enceladus"],
        "voyager": ["Voyager 2", "Golden Record", "Interstellar Space"],
        "pluto": ["New Horizons", "Charon", "Kuiper Belt"],
        "earth": ["EPIC", "Landsat", "Aurora"],
    ]

    /// Next-search predictions from recent history (most recent weighted
    /// highest), excluding what was already searched.
    func predictions(fromHistory history: [String], limit: Int = 5) -> [String] {
        let searched = Set(history.map { $0.lowercased() })
        var scores: [String: Double] = [:]

        for (recency, term) in history.prefix(15).enumerated() {
            let weight = 1.0 / Double(recency + 1)
            let key = term.lowercased()
            let related = Self.associations[key]
                ?? Self.associations.first { key.contains($0.key) }?.value
                ?? []
            for suggestion in related where !searched.contains(suggestion.lowercased()) {
                scores[suggestion, default: 0] += weight
            }
        }

        return scores
            .sorted { $0.value > $1.value }
            .prefix(limit)
            .map(\.key)
    }

    /// Type-ahead: history completions first, then domain associations.
    func suggestions(forPrefix prefix: String, history: [String], limit: Int = 6) -> [String] {
        let normalized = prefix.trimmingCharacters(in: .whitespaces).lowercased()
        guard !normalized.isEmpty else {
            return Array(history.uniqued().prefix(limit))
        }

        var results = history.uniqued()
            .filter { $0.lowercased().hasPrefix(normalized) && $0.lowercased() != normalized }

        let associated = Self.associations.keys
            .filter { $0.hasPrefix(normalized) && $0 != normalized }
            .map { $0.capitalized }
        results.append(contentsOf: associated)

        return Array(results.uniqued().prefix(limit))
    }
}

extension Sequence where Element: Hashable {
    func uniqued() -> [Element] {
        var seen = Set<Element>()
        return filter { seen.insert($0).inserted }
    }
}
