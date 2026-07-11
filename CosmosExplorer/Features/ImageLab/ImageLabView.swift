import Charts
import LegacyImageFramework
import SwiftUI

struct ImageLabView: View {
    @State private var viewModel: ImageLabViewModel
    @State private var comparePosition: CGFloat = 0.5

    init(container: AppContainer, media: SpaceMedia?) {
        _viewModel = State(initialValue: ImageLabViewModel(container: container,
                                                           media: media))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                if viewModel.original == nil && !viewModel.isLoadingImage {
                    pickerSection
                } else {
                    imageStage
                    filterBar
                    if viewModel.processed != nil {
                        compareHint
                    }
                    if let histogram = viewModel.histogram {
                        histogramCard(histogram)
                    }
                    if !viewModel.candidates.isEmpty {
                        changeImageSection
                    }
                }

                if let error = viewModel.errorMessage {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .padding(.horizontal)
                }
            }
            .padding(.vertical)
        }
        .navigationTitle("Image Lab")
        .toolbar {
            if viewModel.processed != nil {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Reset") {
                        viewModel.reset()
                    }
                }
            }
        }
        .task {
            await viewModel.onAppear()
        }
    }

    // MARK: Stage — before/after wipe comparison

    private var imageStage: some View {
        VStack(spacing: 10) {
            ZStack {
                if viewModel.isLoadingImage {
                    ShimmerView()
                        .frame(height: 300)
                } else if let original = viewModel.original {
                    GeometryReader { proxy in
                        ZStack(alignment: .leading) {
                            Image(uiImage: original)
                                .resizable()
                                .scaledToFit()
                                .frame(width: proxy.size.width)

                            if let processed = viewModel.processed {
                                Image(uiImage: processed)
                                    .resizable()
                                    .scaledToFit()
                                    .frame(width: proxy.size.width)
                                    .mask(alignment: .leading) {
                                        Rectangle()
                                            .frame(width: proxy.size.width * comparePosition)
                                    }
                                Rectangle()
                                    .fill(.white)
                                    .frame(width: 2)
                                    .offset(x: proxy.size.width * comparePosition)
                                    .shadow(radius: 2)
                            }
                        }
                    }
                    .aspectRatio(original.size.width / max(original.size.height, 1),
                                 contentMode: .fit)
                }

                if viewModel.isProcessing {
                    ProgressView("Processing in Objective-C…")
                        .padding(14)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 16))
            .padding(.horizontal)

            if viewModel.processed != nil {
                HStack {
                    Text("Before")
                    Slider(value: $comparePosition, in: 0...1)
                    Text("After")
                }
                .font(.caption.weight(.medium))
                .foregroundStyle(.secondary)
                .padding(.horizontal)
            }
        }
    }

    private var compareHint: some View {
        Label(
            "Filter applied by LegacyImageFramework (Objective-C) — drag the slider to compare.",
            systemImage: "arrow.left.and.right"
        )
        .font(.caption2)
        .foregroundStyle(.secondary)
        .padding(.horizontal)
    }

    // MARK: Filters

    private var filterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(LegacyImageOperation.all, id: \.rawValue) { operation in
                    Button {
                        Task { await viewModel.apply(operation) }
                    } label: {
                        VStack(spacing: 5) {
                            Image(systemName: operation.systemImage)
                                .font(.body)
                            Text(operation.displayName)
                                .font(.caption2.weight(.medium))
                        }
                        .frame(width: 74, height: 56)
                        .background(
                            viewModel.appliedFilter == operation
                                ? AnyShapeStyle(.indigo)
                                : AnyShapeStyle(.fill.tertiary),
                            in: RoundedRectangle(cornerRadius: 12)
                        )
                        .foregroundStyle(viewModel.appliedFilter == operation
                                         ? .white : .primary)
                    }
                    .buttonStyle(.plain)
                    .disabled(viewModel.isProcessing)
                }
            }
            .padding(.horizontal)
        }
    }

    // MARK: Histogram (RGB identity → natural channel colors)

    private func histogramCard(_ histogram: HistogramData) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Histogram")
                    .font(.headline)
                Text("Per-channel distribution · computed by LIFHistogram (Objective-C)")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }

            Chart {
                ForEach(channelSeries(histogram), id: \.name) { series in
                    ForEach(Array(series.bins.enumerated()), id: \.offset) { bin, value in
                        LineMark(
                            x: .value("Level", bin),
                            y: .value("Count", value),
                            series: .value("Channel", series.name)
                        )
                        .foregroundStyle(series.color.opacity(0.85))
                        .lineStyle(StrokeStyle(lineWidth: 1.5))
                    }
                }
            }
            .chartXAxis(.hidden)
            .chartYAxis(.hidden)
            .frame(height: 120)

            HStack(spacing: 14) {
                legendDot("Red", .red)
                legendDot("Green", .green)
                legendDot("Blue", .blue)
                Spacer()
                Text("\(histogram.pixelCount.formatted()) px sampled")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(.fill.tertiary, in: RoundedRectangle(cornerRadius: 14))
        .padding(.horizontal)
    }

    private struct ChannelSeries {
        let name: String
        let bins: [Int]
        let color: Color
    }

    private func channelSeries(_ histogram: HistogramData) -> [ChannelSeries] {
        // Downsample 256 bins → 64 for a smooth, cheap line.
        func condense(_ bins: [Int]) -> [Int] {
            stride(from: 0, to: bins.count, by: 4).map { start in
                bins[start..<min(start + 4, bins.count)].reduce(0, +)
            }
        }
        return [
            ChannelSeries(name: "Red", bins: condense(histogram.red), color: .red),
            ChannelSeries(name: "Green", bins: condense(histogram.green), color: .green),
            ChannelSeries(name: "Blue", bins: condense(histogram.blue), color: .blue),
        ]
    }

    private func legendDot(_ label: String, _ color: Color) -> some View {
        HStack(spacing: 4) {
            Circle()
                .fill(color)
                .frame(width: 7, height: 7)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: Pickers

    private var pickerSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            ContentUnavailableView(
                "Pick an image to analyze",
                systemImage: "wand.and.stars",
                description: Text(viewModel.candidates.isEmpty
                    ? "Browse the Gallery or Explore tab first — recently viewed images appear here."
                    : "Choose one of your recently viewed NASA images below.")
            )
            if !viewModel.candidates.isEmpty {
                candidateStrip
            }
        }
    }

    private var changeImageSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Recently Viewed")
                .font(.subheadline.weight(.semibold))
                .padding(.horizontal)
            candidateStrip
        }
    }

    private var candidateStrip: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: 8) {
                ForEach(viewModel.candidates) { candidate in
                    Button {
                        Task { await viewModel.pick(candidate) }
                    } label: {
                        RemoteImage(url: candidate.imageURL)
                            .frame(width: 100, height: 74)
                            .clipShape(RoundedRectangle(cornerRadius: 10))
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
        }
    }
}
