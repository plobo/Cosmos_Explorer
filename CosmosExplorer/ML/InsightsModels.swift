import Foundation

struct CountedItem: Sendable, Identifiable, Hashable {
    var id: String { label }
    let label: String
    let count: Int
}

struct ActivityBucket: Sendable, Identifiable, Hashable {
    var id: Date { periodStart }
    let periodStart: Date
    let count: Int
}

struct Recommendation: Sendable, Identifiable, Hashable {
    var id: String { subject }
    let subject: String
    /// 0...1
    let confidence: Double
    let reason: String
}

/// Everything the Insights dashboard renders, computed from the stored
/// interaction history.
struct UserInsights: Sendable {
    let totalEvents: Int
    let favoriteCategory: CountedItem?
    let favoriteCategoryConfidence: Double
    let topCategories: [CountedItem]
    let topSearches: [CountedItem]
    let mostViewed: [CountedItem]
    let dailyActivity: [ActivityBucket]
    let monthlyActivity: [ActivityBucket]
    let recommendations: [Recommendation]
    let predictedSearches: [String]

    static let empty = UserInsights(
        totalEvents: 0,
        favoriteCategory: nil,
        favoriteCategoryConfidence: 0,
        topCategories: [],
        topSearches: [],
        mostViewed: [],
        dailyActivity: [],
        monthlyActivity: [],
        recommendations: [],
        predictedSearches: []
    )
}
