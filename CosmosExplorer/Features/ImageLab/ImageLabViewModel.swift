import Foundation
import LegacyImageFramework
import Observation
import UIKit

/// Image Lab: applies LegacyImageFramework (Objective-C) filters to NASA
/// imagery with a before/after comparison and channel histograms.
@MainActor
@Observable
final class ImageLabViewModel {
    struct Pickable: Sendable, Identifiable, Hashable {
        let id: String
        let title: String
        let imageURL: URL?
    }

    private(set) var media: SpaceMedia?
    private(set) var original: UIImage?
    private(set) var processed: UIImage?
    private(set) var appliedFilter: LegacyImageOperation?
    private(set) var histogram: HistogramData?
    private(set) var isProcessing = false
    private(set) var isLoadingImage = false
    private(set) var errorMessage: String?
    private(set) var candidates: [Pickable] = []

    private let interactions: any InteractionRecording

    init(container: AppContainer, media: SpaceMedia?) {
        self.interactions = container.interactionRepository
        self.media = media
    }

    func onAppear() async {
        if let media, original == nil {
            await loadImage(from: media.bestImageURL, title: media.title)
        }
        if candidates.isEmpty {
            let recents = (try? await interactions.recentlyViewed(limit: 20)) ?? []
            candidates = recents
                .filter { $0.imageURL != nil }
                .map { Pickable(id: $0.id, title: $0.title, imageURL: $0.imageURL) }
        }
    }

    func pick(_ candidate: Pickable) async {
        await loadImage(from: candidate.imageURL, title: candidate.title)
    }

    func apply(_ operation: LegacyImageOperation) async {
        guard let source = original, !isProcessing else { return }
        isProcessing = true
        errorMessage = nil
        do {
            // SwiftUI → Swift concurrency → Objective-C framework → UIImage.
            let result = try await LegacyImageProcessor.applyAsync(operation, to: source)
            processed = result
            appliedFilter = operation
            histogram = await HistogramData.compute(for: result)
        } catch {
            errorMessage = error.localizedDescription
        }
        isProcessing = false
    }

    func reset() {
        processed = nil
        appliedFilter = nil
        Task { [weak self] in
            guard let self, let original else { return }
            histogram = await HistogramData.compute(for: original)
        }
    }

    private func loadImage(from url: URL?, title: String) async {
        guard let url else { return }
        isLoadingImage = true
        errorMessage = nil
        processed = nil
        appliedFilter = nil
        do {
            let image = try await ImageCache.shared.image(for: url)
            original = image
            histogram = await HistogramData.compute(for: image)
        } catch {
            errorMessage = error.localizedDescription
        }
        isLoadingImage = false
    }
}
