import Testing
import UIKit
@testable import CosmosExplorer

/// Regression coverage for the simulator "Failed to create espresso
/// context" failure: these tests run Vision's Core ML models inside the
/// simulator, which only works with the CPU compute-device pinning in
/// `ImageAnalysisService`.
@Suite("ImageAnalysisService (Vision / Core ML)")
struct ImageAnalysisServiceTests {
    private func makeImage(hue: CGFloat) -> UIImage {
        let size = CGSize(width: 64, height: 64)
        return UIGraphicsImageRenderer(size: size).image { context in
            UIColor(hue: hue, saturation: 0.8, brightness: 0.9, alpha: 1).setFill()
            context.fill(CGRect(origin: .zero, size: size))
            UIColor.white.setFill()
            context.fill(CGRect(x: 8, y: 8, width: 24, height: 24))
        }
    }

    @Test("Similarity runs on the simulator and returns a valid score")
    func similarityProducesValidScore() async throws {
        let service = ImageAnalysisService()
        let result = try await service.similarity(
            between: makeImage(hue: 0.6),
            and: makeImage(hue: 0.62)
        )

        #expect((0...1).contains(result.similarity))
        #expect(result.distance >= 0)
    }

    @Test("An image is more similar to itself than to a different one")
    func identityBeatsDifference() async throws {
        let service = ImageAnalysisService()
        let base = makeImage(hue: 0.6)

        let identical = try await service.similarity(between: base, and: base)
        let different = try await service.similarity(between: base,
                                                     and: makeImage(hue: 0.05))

        #expect(identical.similarity >= different.similarity)
        #expect(identical.distance <= different.distance)
    }

    @Test("Classification does not throw on the simulator")
    func classificationRuns() async throws {
        let service = ImageAnalysisService()
        // Synthetic images may yield zero confident labels; the point is
        // that the Core ML request executes without an espresso failure.
        _ = try await service.classify(makeImage(hue: 0.3))
    }
}
