import Charts
import SwiftUI

/// AI Insights dashboard: personalization computed on-device from the
/// Core Data interaction history, rendered with Swift Charts.
/// Chart discipline: counts are magnitude → one hue throughout; single
/// series → the title names it (no legend); values live in text color.
struct InsightsView: View {
    let container: AppContainer
    @State private var viewModel: InsightsViewModel

    init(container: AppContainer) {
        self.container = container
        _viewModel = State(initialValue: InsightsViewModel(container: container))
    }

    var body: some View {
        ScrollView {
            if viewModel.insights.totalEvents == 0 && !viewModel.isLoading {
                ContentUnavailableView(
                    "No insights yet",
                    systemImage: "chart.xyaxis.line",
                    description: Text("Search, browse, and favorite content — the on-device engine learns from every interaction.")
                )
                .padding(.top, 80)
            } else {
                VStack(alignment: .leading, spacing: 24) {
                    summaryHeader

                    if !viewModel.insights.recommendations.isEmpty {
                        recommendationsSection
                    }

                    if !viewModel.insights.predictedSearches.isEmpty {
                        predictionsSection
                    }

                    chartCard(title: "Daily Activity", subtitle: "Interactions · last 14 days") {
                        dailyChart
                    }

                    chartCard(title: "Monthly Activity", subtitle: "Interactions · last 6 months") {
                        monthlyChart
                    }

                    if !viewModel.insights.topCategories.isEmpty {
                        chartCard(title: "Top Categories", subtitle: "Searches, views, and favorites") {
                            categoriesChart
                        }
                    }

                    if !viewModel.insights.topSearches.isEmpty {
                        listCard(title: "Search Frequency", items: viewModel.insights.topSearches)
                    }

                    if !viewModel.insights.mostViewed.isEmpty {
                        listCard(title: "Most Viewed", items: viewModel.insights.mostViewed)
                    }

                    similarityLink
                    imageLabLink
                }
                .padding()
            }
        }
        .navigationTitle("AI Insights")
        .task {
            await viewModel.load()
        }
        .refreshable {
            await viewModel.load()
        }
    }

    // MARK: Sections

    private var summaryHeader: some View {
        HStack(spacing: 12) {
            statTile(value: "\(viewModel.insights.totalEvents)", label: "Interactions")
            if let favorite = viewModel.insights.favoriteCategory {
                statTile(
                    value: favorite.label,
                    label: "Favorite Category · \(Int(viewModel.insights.favoriteCategoryConfidence * 100))% confidence"
                )
            }
        }
    }

    private func statTile(value: String, label: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(value)
                .font(.title2.bold())
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(label)
                .font(.caption2)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(.fill.tertiary, in: RoundedRectangle(cornerRadius: 14))
    }

    private var recommendationsSection: some View {
        chartCard(title: "Recommended for You",
                  subtitle: "Content-based engine · confidence per suggestion") {
            VStack(spacing: 10) {
                ForEach(viewModel.insights.recommendations) { recommendation in
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text(recommendation.subject)
                                .font(.subheadline.weight(.semibold))
                            Spacer()
                            Text("\(Int(recommendation.confidence * 100))%")
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                        }
                        GeometryReader { proxy in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(.fill.secondary)
                                Capsule()
                                    .fill(.indigo)
                                    .frame(width: proxy.size.width
                                           * recommendation.confidence)
                            }
                        }
                        .frame(height: 6)
                        Text(recommendation.reason)
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var predictionsSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Predicted Next Searches")
                .font(.headline)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(viewModel.insights.predictedSearches, id: \.self) { term in
                        Label(term, systemImage: "wand.and.rays")
                            .font(.caption.weight(.medium))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 7)
                            .background(.indigo.opacity(0.2), in: Capsule())
                    }
                }
            }
        }
    }

    // MARK: Charts (single hue — counts are magnitude, not identity)

    private var dailyChart: some View {
        Chart(viewModel.insights.dailyActivity) { bucket in
            BarMark(
                x: .value("Day", bucket.periodStart, unit: .day),
                y: .value("Interactions", bucket.count)
            )
            .foregroundStyle(.indigo)
            .cornerRadius(3)
        }
        .chartYAxis {
            AxisMarks(position: .trailing) { _ in
                AxisGridLine().foregroundStyle(.quaternary)
                AxisValueLabel().font(.caption2)
            }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .day, count: 3)) { _ in
                AxisValueLabel(format: .dateTime.day().month(.abbreviated))
                    .font(.caption2)
            }
        }
        .frame(height: 160)
    }

    private var monthlyChart: some View {
        Chart(viewModel.insights.monthlyActivity) { bucket in
            BarMark(
                x: .value("Month", bucket.periodStart, unit: .month),
                y: .value("Interactions", bucket.count)
            )
            .foregroundStyle(.indigo)
            .cornerRadius(3)
        }
        .chartYAxis {
            AxisMarks(position: .trailing) { _ in
                AxisGridLine().foregroundStyle(.quaternary)
                AxisValueLabel().font(.caption2)
            }
        }
        .chartXAxis {
            AxisMarks(values: .stride(by: .month)) { _ in
                AxisValueLabel(format: .dateTime.month(.narrow))
                    .font(.caption2)
            }
        }
        .frame(height: 140)
    }

    private var categoriesChart: some View {
        Chart(viewModel.insights.topCategories) { item in
            BarMark(
                x: .value("Count", item.count),
                y: .value("Category", item.label)
            )
            .foregroundStyle(.indigo)
            .cornerRadius(3)
            .annotation(position: .trailing, alignment: .leading) {
                Text("\(item.count)")
                    .font(.caption2.monospacedDigit())
                    .foregroundStyle(.secondary)
            }
        }
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks { _ in
                AxisValueLabel().font(.caption)
            }
        }
        .frame(height: CGFloat(viewModel.insights.topCategories.count) * 34 + 16)
    }

    private func chartCard(title: String, subtitle: String,
                           @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            content()
        }
        .padding(14)
        .background(.fill.tertiary, in: RoundedRectangle(cornerRadius: 14))
    }

    private func listCard(title: String, items: [CountedItem]) -> some View {
        chartCard(title: title, subtitle: "Top \(items.count)") {
            VStack(spacing: 8) {
                ForEach(items) { item in
                    HStack {
                        Text(item.label)
                            .font(.subheadline)
                            .lineLimit(1)
                        Spacer()
                        Text("\(item.count)")
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var similarityLink: some View {
        NavigationLink {
            ImageSimilarityView(container: container)
        } label: {
            toolCard(title: "Image Similarity",
                     subtitle: "Compare two NASA images with on-device Core ML",
                     systemImage: "square.on.square.badge.person.crop")
        }
        .buttonStyle(.plain)
    }

    private var imageLabLink: some View {
        NavigationLink {
            ImageLabView(container: container, media: nil)
        } label: {
            toolCard(title: "Image Lab",
                     subtitle: "Enhance NASA imagery with the legacy Objective-C framework",
                     systemImage: "wand.and.stars")
        }
        .buttonStyle(.plain)
    }

    private func toolCard(title: String, subtitle: String,
                          systemImage: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: systemImage)
                .font(.title2)
                .frame(width: 48, height: 48)
                .background(.indigo.opacity(0.3), in: RoundedRectangle(cornerRadius: 12))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.headline)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(12)
        .background(.fill.tertiary, in: RoundedRectangle(cornerRadius: 14))
    }
}
