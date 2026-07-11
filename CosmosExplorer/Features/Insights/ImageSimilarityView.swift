import Observation
import SwiftUI
import UIKit

/// Pick two NASA images from your history; Vision feature prints predict
/// similarity, and the built-in classifier reports object/scene categories.
@MainActor
@Observable
final class ImageSimilarityViewModel {
    struct Pickable: Sendable, Identifiable, Hashable {
        let id: String
        let title: String
        let imageURL: URL?
    }

    private(set) var candidates: [Pickable] = []
    var leftSelection: Pickable?
    var rightSelection: Pickable?
    private(set) var result: ImageSimilarityResult?
    private(set) var isComparing = false
    private(set) var errorMessage: String?

    private let interactions: any InteractionRecording
    private let favorites: FavoritesUseCase
    private let analysis: ImageAnalysisService

    init(container: AppContainer) {
        self.interactions = container.interactionRepository
        self.favorites = container.favoritesUseCase
        self.analysis = container.imageAnalysis
    }

    func loadCandidates() async {
        var pool: [Pickable] = []
        if let recents = try? await interactions.recentlyViewed(limit: 20) {
            pool += recents.map { Pickable(id: $0.id, title: $0.title, imageURL: $0.imageURL) }
        }
        if let favorites = try? await favorites.favorites() {
            pool += favorites
                .filter { $0.kind == .image }
                .map { Pickable(id: $0.id, title: $0.title, imageURL: $0.imageURL) }
        }
        candidates = pool.uniqued().filter { $0.imageURL != nil }
    }

    func compare() async {
        guard let leftURL = leftSelection?.imageURL,
              let rightURL = rightSelection?.imageURL else { return }
        isComparing = true
        errorMessage = nil
        result = nil
        do {
            async let leftImage = ImageCache.shared.image(for: leftURL)
            async let rightImage = ImageCache.shared.image(for: rightURL)
            let (left, right) = try await (leftImage, rightImage)
            result = try await analysis.similarity(between: left, and: right)
        } catch {
            errorMessage = error.localizedDescription
        }
        isComparing = false
    }
}

struct ImageSimilarityView: View {
    @State private var viewModel: ImageSimilarityViewModel

    init(container: AppContainer) {
        _viewModel = State(initialValue: ImageSimilarityViewModel(container: container))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if viewModel.candidates.isEmpty {
                    ContentUnavailableView(
                        "Nothing to compare",
                        systemImage: "photo.stack",
                        description: Text("View or favorite a few images first, then come back.")
                    )
                    .padding(.top, 60)
                } else {
                    selectionRow

                    picker(title: "Pick the first image", binding: $viewModel.leftSelection)
                    picker(title: "Pick the second image", binding: $viewModel.rightSelection)

                    Button {
                        Task { await viewModel.compare() }
                    } label: {
                        if viewModel.isComparing {
                            ProgressView()
                                .frame(maxWidth: .infinity)
                        } else {
                            Label("Compare with Core ML", systemImage: "sparkles")
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(viewModel.leftSelection == nil
                              || viewModel.rightSelection == nil
                              || viewModel.isComparing)

                    if let error = viewModel.errorMessage {
                        Text(error)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }

                    if let result = viewModel.result {
                        resultCard(result)
                    }
                }
            }
            .padding()
        }
        .navigationTitle("Image Similarity")
        .task {
            await viewModel.loadCandidates()
        }
    }

    private var selectionRow: some View {
        HStack(spacing: 12) {
            selectionSlot(viewModel.leftSelection)
            Image(systemName: "arrow.left.arrow.right")
                .foregroundStyle(.secondary)
            selectionSlot(viewModel.rightSelection)
        }
        .frame(maxWidth: .infinity)
    }

    private func selectionSlot(_ pick: ImageSimilarityViewModel.Pickable?) -> some View {
        Group {
            if let pick {
                RemoteImage(url: pick.imageURL)
            } else {
                ZStack {
                    Rectangle().fill(.fill.tertiary)
                    Image(systemName: "plus")
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(width: 140, height: 110)
        .clipShape(RoundedRectangle(cornerRadius: 12))
    }

    private func picker(title: String,
                        binding: Binding<ImageSimilarityViewModel.Pickable?>) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.semibold))
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 8) {
                    ForEach(viewModel.candidates) { candidate in
                        Button {
                            binding.wrappedValue = candidate
                        } label: {
                            RemoteImage(url: candidate.imageURL)
                                .frame(width: 84, height: 64)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                                .overlay {
                                    if binding.wrappedValue == candidate {
                                        RoundedRectangle(cornerRadius: 8)
                                            .strokeBorder(.indigo, lineWidth: 3)
                                    }
                                }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private func resultCard(_ result: ImageSimilarityResult) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Similarity")
                    .font(.headline)
                Spacer()
                Text("\(Int(result.similarity * 100))%")
                    .font(.title2.bold())
                    .foregroundStyle(.indigo)
            }
            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule().fill(.fill.secondary)
                    Capsule()
                        .fill(.indigo)
                        .frame(width: proxy.size.width * result.similarity)
                }
            }
            .frame(height: 8)

            Text("Feature-print distance: \(String(format: "%.3f", result.distance))")
                .font(.caption)
                .foregroundStyle(.secondary)

            if !result.sharedCategories.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Shared categories")
                        .font(.subheadline.weight(.semibold))
                    FlowChips(labels: result.sharedCategories)
                }
            }

            categoryColumn("First image", result.leftCategories)
            categoryColumn("Second image", result.rightCategories)
        }
        .padding(14)
        .background(.fill.tertiary, in: RoundedRectangle(cornerRadius: 14))
    }

    private func categoryColumn(_ title: String, _ tags: [ImageClassification]) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title)
                .font(.subheadline.weight(.semibold))
            FlowChips(labels: tags.prefix(5).map {
                "\($0.label) \(Int($0.confidence * 100))%"
            })
        }
    }
}

private struct FlowChips: View {
    let labels: [String]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(labels, id: \.self) { label in
                    Text(label)
                        .font(.caption2.weight(.medium))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(.indigo.opacity(0.2), in: Capsule())
                }
            }
        }
    }
}
