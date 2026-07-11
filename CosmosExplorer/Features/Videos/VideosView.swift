import SwiftUI

struct VideosView: View {
    @State private var viewModel: VideosViewModel

    init(container: AppContainer) {
        _viewModel = State(initialValue: VideosViewModel(container: container))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                topicPicker

                if let error = viewModel.errorMessage {
                    ErrorStateView(message: error) {
                        viewModel.reload()
                    }
                } else if viewModel.isLoading && viewModel.items.isEmpty {
                    loadingGrid
                } else if viewModel.items.isEmpty {
                    ContentUnavailableView(
                        "No videos found",
                        systemImage: "video.slash",
                        description: Text("Try another topic.")
                    )
                    .padding(.top, 60)
                } else {
                    MediaGrid(items: viewModel.items) { item in
                        viewModel.loadMoreIfNeeded(after: item)
                    }
                    if viewModel.isLoadingMore {
                        ProgressView()
                            .padding()
                    }
                }
            }
            .padding(.vertical)
        }
        .navigationTitle("Videos")
        .task {
            await viewModel.loadInitial()
        }
        .refreshable {
            await viewModel.refresh()
        }
    }

    private var topicPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(VideoTopic.allCases) { topic in
                    Button {
                        viewModel.topic = topic
                    } label: {
                        Label(topic.rawValue, systemImage: topic.systemImage)
                            .font(.subheadline.weight(.medium))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                viewModel.topic == topic
                                    ? AnyShapeStyle(.indigo)
                                    : AnyShapeStyle(.fill.tertiary),
                                in: Capsule()
                            )
                            .foregroundStyle(viewModel.topic == topic ? .white : .primary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
        }
    }

    private var loadingGrid: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12),
                            GridItem(.flexible(), spacing: 12)],
                  spacing: 12) {
            ForEach(0..<6, id: \.self) { _ in
                ShimmerView()
                    .frame(height: 150)
                    .clipShape(RoundedRectangle(cornerRadius: 12))
            }
        }
        .padding(.horizontal)
    }
}
