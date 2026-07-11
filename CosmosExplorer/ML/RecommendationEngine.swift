import Foundation

/// Content-based recommender: builds a category-affinity vector from the
/// user's interaction history (favorites weigh more than views, views more
/// than searches) and scores a curated candidate pool against it,
/// excluding anything the user has already touched.
struct RecommendationEngine: Sendable {
    struct Candidate: Sendable {
        let subject: String
        let tags: [String]
        let blurb: String
    }

    static let candidates: [Candidate] = [
        Candidate(subject: "Voyager 1", tags: ["Apollo", "Voyager", "Exploration", "Space"],
                  blurb: "You explore historic missions"),
        Candidate(subject: "Voyager 2", tags: ["Voyager", "Neptune", "Uranus", "Exploration"],
                  blurb: "The grand tour of the outer planets"),
        Candidate(subject: "Ingenuity Helicopter", tags: ["Mars", "Perseverance", "Curiosity"],
                  blurb: "You follow the Mars program"),
        Candidate(subject: "Europa Clipper", tags: ["Jupiter", "Exploration", "Space"],
                  blurb: "Ocean worlds beyond the asteroid belt"),
        Candidate(subject: "Cassini", tags: ["Saturn", "Exploration"],
                  blurb: "Thirteen years orbiting Saturn"),
        Candidate(subject: "Artemis II", tags: ["Artemis", "Moon", "Apollo"],
                  blurb: "Humanity's return to lunar orbit"),
        Candidate(subject: "James Webb Deep Field", tags: ["James Webb", "Hubble", "Space"],
                  blurb: "You browse deep-space observatories"),
        Candidate(subject: "Hubble Ultra Deep Field", tags: ["Hubble", "James Webb", "Space"],
                  blurb: "Ten thousand galaxies in one frame"),
        Candidate(subject: "New Horizons", tags: ["Pluto", "Exploration", "Voyager"],
                  blurb: "First close look at Pluto"),
        Candidate(subject: "Parker Solar Probe", tags: ["Space", "Earth", "Exploration"],
                  blurb: "Touching the Sun"),
        Candidate(subject: "Curiosity Rover", tags: ["Mars", "Perseverance"],
                  blurb: "A decade of Gale Crater science"),
        Candidate(subject: "Skylab", tags: ["Apollo", "International Space Station", "Exploration"],
                  blurb: "America's first space station"),
    ]

    private static let weights: [InteractionRecord.Kind: Double] = [
        .favorite: 3.0,
        .view: 2.0,
        .search: 1.0,
    ]

    func recommend(from events: [InteractionRecord], limit: Int = 5) -> [Recommendation] {
        guard !events.isEmpty else { return [] }

        var affinity: [String: Double] = [:]
        var touchedSubjects = Set<String>()
        for event in events {
            affinity[event.category, default: 0] += Self.weights[event.kind] ?? 1
            touchedSubjects.insert(event.subject.lowercased())
        }
        let totalAffinity = affinity.values.reduce(0, +)
        guard totalAffinity > 0 else { return [] }

        let scored: [(Candidate, Double)] = Self.candidates
            .filter { !touchedSubjects.contains($0.subject.lowercased()) }
            .compactMap { candidate in
                let score = candidate.tags.reduce(0.0) { $0 + (affinity[$1] ?? 0) }
                guard score > 0 else { return nil }
                // Normalize by the strongest possible score for a stable
                // 0...1 confidence.
                let maxPossible = affinity.values.sorted(by: >).prefix(candidate.tags.count)
                    .reduce(0, +)
                return (candidate, min(1, score / max(maxPossible, 1)))
            }

        return scored
            .sorted { $0.1 > $1.1 }
            .prefix(limit)
            .map { candidate, confidence in
                Recommendation(subject: candidate.subject,
                               confidence: confidence,
                               reason: candidate.blurb)
            }
    }
}
