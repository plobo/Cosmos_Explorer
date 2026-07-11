import Foundation
import Testing
@testable import CosmosExplorer

@Suite("Search intent classification")
struct SearchIntentClassifierTests {
    private let classifier = SearchIntentClassifier()

    @Test("Planets are recognized", arguments: ["Mars", "jupiter", "  Saturn  "])
    func recognizesPlanets(query: String) {
        guard case .planet = classifier.classify(query) else {
            Issue.record("Expected planet intent for \(query)")
            return
        }
    }

    @Test("Catalog missions resolve with curated data")
    func recognizesCatalogMissions() {
        guard case .mission(let mission) = classifier.classify("Apollo 11") else {
            Issue.record("Expected mission intent")
            return
        }
        #expect(mission.name == "Apollo 11")
        #expect(mission.crew.count == 3)
    }

    @Test("Unknown program queries fall back to generic missions")
    func genericMissionFallback() {
        guard case .mission(let mission) = classifier.classify("apollo 8") else {
            Issue.record("Expected mission intent")
            return
        }
        #expect(mission.crew.isEmpty)
    }

    @Test("Rovers and telescopes are recognized")
    func roversAndTelescopes() {
        guard case .rover(let rover) = classifier.classify("Perseverance") else {
            Issue.record("Expected rover intent")
            return
        }
        #expect(rover == .perseverance)

        guard case .telescope(let name) = classifier.classify("james webb photos") else {
            Issue.record("Expected telescope intent")
            return
        }
        #expect(name == "James Webb")
    }

    @Test("Anything else is a general search")
    func generalFallback() {
        guard case .general = classifier.classify("nebula") else {
            Issue.record("Expected general intent")
            return
        }
    }
}

@Suite("Insights engine")
struct InsightsEngineTests {
    @Test("Favorite category follows weighted interactions (spec example)")
    func favoriteCategory() async throws {
        let store = InMemoryInteractionStore()
        // Moon, Mars, Mars, Mars → favorite: Mars
        try await store.record(InteractionRecord(kind: .favorite, subject: "Moonrise", category: "Moon"))
        try await store.record(InteractionRecord(kind: .favorite, subject: "Dunes", category: "Mars"))
        try await store.record(InteractionRecord(kind: .favorite, subject: "Crater", category: "Mars"))
        try await store.record(InteractionRecord(kind: .favorite, subject: "Rover", category: "Mars"))

        let engine = InsightsEngine(interactions: store)
        let insights = try await engine.computeInsights()

        #expect(insights.favoriteCategory?.label == "Mars")
        #expect(insights.favoriteCategoryConfidence > 0.5)
        #expect(insights.totalEvents == 4)
    }

    @Test("Empty history produces empty insights")
    func emptyHistory() async throws {
        let engine = InsightsEngine(interactions: InMemoryInteractionStore())
        let insights = try await engine.computeInsights()
        #expect(insights.totalEvents == 0)
        #expect(insights.favoriteCategory == nil)
    }

    @Test("Daily buckets cover a contiguous 14-day window")
    func dailyBuckets() async throws {
        let store = InMemoryInteractionStore()
        try await store.record(InteractionRecord(kind: .search, subject: "Mars", category: "Mars"))
        let engine = InsightsEngine(interactions: store)

        let insights = try await engine.computeInsights()
        #expect(insights.dailyActivity.count == 14)
        #expect(insights.dailyActivity.map(\.count).reduce(0, +) == 1)
    }
}

@Suite("Recommendation engine")
struct RecommendationEngineTests {
    @Test("Mission viewers get mission recommendations (spec example)")
    func recommendsFromMissionHistory() {
        // Viewed Apollo, Artemis, ISS → recommend something like Voyager.
        let events = [
            InteractionRecord(kind: .view, subject: "Apollo 11", category: "Apollo"),
            InteractionRecord(kind: .view, subject: "Artemis I", category: "Artemis"),
            InteractionRecord(kind: .view, subject: "ISS", category: "International Space Station"),
        ]
        let recommendations = RecommendationEngine().recommend(from: events)

        #expect(!recommendations.isEmpty)
        #expect(recommendations.contains { $0.subject.contains("Voyager") })
        // Never recommend what was already interacted with.
        #expect(!recommendations.contains { $0.subject == "Apollo 11" })
        // Confidences are valid probabilities, sorted descending.
        #expect(recommendations.allSatisfy { (0...1).contains($0.confidence) })
        #expect(recommendations.map(\.confidence)
            == recommendations.map(\.confidence).sorted(by: >))
    }

    @Test("No history means no recommendations")
    func emptyHistory() {
        #expect(RecommendationEngine().recommend(from: []).isEmpty)
    }
}

@Suite("Search predictor")
struct SearchPredictorTests {
    @Test("Mars-rover history suggests Ingenuity (spec example)")
    func predictsIngenuity() {
        // Mars, Curiosity, Perseverance → suggest Ingenuity Helicopter.
        let history = ["Perseverance", "Curiosity", "Mars"]
        let predictions = SearchPredictor().predictions(fromHistory: history)

        #expect(predictions.contains("Ingenuity Helicopter"))
        // Never suggest what was already searched.
        #expect(!predictions.contains { history.map { $0.lowercased() }
            .contains($0.lowercased()) })
    }

    @Test("Prefix suggestions combine history and domain terms")
    func prefixSuggestions() {
        let suggestions = SearchPredictor().suggestions(
            forPrefix: "ap",
            history: ["Apollo 11", "Mars"]
        )
        #expect(suggestions.contains("Apollo 11"))
    }
}
