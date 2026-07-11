import Foundation
import Observation

@MainActor
@Observable
final class InsightsViewModel {
    private(set) var insights: UserInsights = .empty
    private(set) var isLoading = false
    private(set) var errorMessage: String?

    private let engine: InsightsEngine

    init(container: AppContainer) {
        self.engine = container.insightsEngine
    }

    func load() async {
        isLoading = insights.totalEvents == 0
        do {
            insights = try await engine.computeInsights()
            errorMessage = nil
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }
}
