import SwiftUI

struct GalleryView: View {
    @State private var viewModel: GalleryViewModel

    init(container: AppContainer) {
        _viewModel = State(initialValue: GalleryViewModel(container: container))
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                categoryPicker

                if let error = viewModel.errorMessage {
                    ErrorStateView(message: error) {
                        viewModel.reload()
                    }
                } else if viewModel.isLoading && viewModel.items.isEmpty {
                    loadingGrid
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
        .navigationTitle("Gallery")
        .task {
            await viewModel.loadInitial()
        }
        .refreshable {
            await viewModel.refresh()
        }
    }

    private var categoryPicker: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(GalleryCategory.allCases) { category in
                    Button {
                        viewModel.category = category
                    } label: {
                        Label(category.rawValue, systemImage: category.systemImage)
                            .font(.subheadline.weight(.medium))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                viewModel.category == category
                                    ? AnyShapeStyle(.indigo)
                                    : AnyShapeStyle(.fill.tertiary),
                                in: Capsule()
                            )
                            .foregroundStyle(viewModel.category == category
                                             ? .white : .primary)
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
