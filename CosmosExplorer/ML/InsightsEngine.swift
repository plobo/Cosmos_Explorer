import Foundation

/// Aggregates the interaction history stored in Core Data into the
/// insights the dashboard renders. An actor so heavy aggregation stays off
/// the main thread while remaining data-race free.
actor InsightsEngine {
    private let interactions: any InteractionRecording
    private let recommender: RecommendationEngine
    private let predictor: SearchPredictor

    init(interactions: any InteractionRecording,
         recommender: RecommendationEngine = RecommendationEngine(),
         predictor: SearchPredictor = SearchPredictor()) {
        self.interactions = interactions
        self.recommender = recommender
        self.predictor = predictor
    }

    func computeInsights(since: Date? = nil) async throws -> UserInsights {
        let events = try await interactions.events(since: since)
        guard !events.isEmpty else { return .empty }

        // Category affinity (favorites weigh 3x, views 2x, searches 1x).
        var weightedCategories: [String: Double] = [:]
        var categoryCounts: [String: Int] = [:]
        var searchCounts: [String: Int] = [:]
        var viewCounts: [String: Int] = [:]

        for event in events {
            let weight: Double = switch event.kind {
            case .favorite: 3
            case .view: 2
            case .search: 1
            }
            weightedCategories[event.category, default: 0] += weight
            categoryCounts[event.category, default: 0] += 1
            switch event.kind {
            case .search: searchCounts[event.subject, default: 0] += 1
            case .view: viewCounts[event.subject, default: 0] += 1
            case .favorite: break
            }
        }

        let totalWeight = weightedCategories.values.reduce(0, +)
        let topWeighted = weightedCategories.max { $0.value < $1.value }
        let favoriteCategory = topWeighted.map {
            CountedItem(label: $0.key, count: categoryCounts[$0.key] ?? 0)
        }
        let confidence = totalWeight > 0 ? (topWeighted?.value ?? 0) / totalWeight : 0

        let searchHistory = events
            .filter { $0.kind == .search }
            .sorted { $0.timestamp > $1.timestamp }
            .map(\.subject)

        return UserInsights(
            totalEvents: events.count,
            favoriteCategory: favoriteCategory,
            favoriteCategoryConfidence: confidence,
            topCategories: Self.top(categoryCounts, limit: 6),
            topSearches: Self.top(searchCounts, limit: 6),
            mostViewed: Self.top(viewCounts, limit: 6),
            dailyActivity: Self.buckets(for: events, component: .day, span: 14),
            monthlyActivity: Self.buckets(for: events, component: .month, span: 6),
            recommendations: recommender.recommend(from: events),
            predictedSearches: predictor.predictions(fromHistory: searchHistory)
        )
    }

    // MARK: - Aggregation helpers

    private static func top(_ counts: [String: Int], limit: Int) -> [CountedItem] {
        counts
            .sorted { $0.value > $1.value }
            .prefix(limit)
            .map { CountedItem(label: $0.key, count: $0.value) }
    }

    private static func buckets(
        for events: [InteractionRecord],
        component: Calendar.Component,
        span: Int
    ) -> [ActivityBucket] {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .current

        var counts: [Date: Int] = [:]
        for event in events {
            let start: Date? = switch component {
            case .day:
                calendar.startOfDay(for: event.timestamp)
            default:
                calendar.date(from: calendar.dateComponents([.year, .month],
                                                            from: event.timestamp))
            }
            if let start {
                counts[start, default: 0] += 1
            }
        }

        // Fill the window so charts show gaps as zero, not missing bars.
        var buckets: [ActivityBucket] = []
        let anchor: Date = switch component {
        case .day: calendar.startOfDay(for: .now)
        default: calendar.date(from: calendar.dateComponents([.year, .month], from: .now)) ?? .now
        }
        for offset in 0..<span {
            let start: Date? = switch component {
            case .day: calendar.date(byAdding: .day, value: -offset, to: anchor)
            default: calendar.date(byAdding: .month, value: -offset, to: anchor)
            }
            if let start {
                buckets.append(ActivityBucket(periodStart: start, count: counts[start] ?? 0))
            }
        }
        return buckets.sorted { $0.periodStart < $1.periodStart }
    }
}
