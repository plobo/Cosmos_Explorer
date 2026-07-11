import SwiftUI

struct FavoritesView: View {
    @State private var viewModel: FavoritesViewModel

    init(container: AppContainer) {
        _viewModel = State(initialValue: FavoritesViewModel(container: container))
    }

    var body: some View {
        Group {
            if viewModel.favorites.isEmpty && !viewModel.isLoading {
                ContentUnavailableView(
                    "No favorites yet",
                    systemImage: "heart",
                    description: Text("Save images, planets, missions, and rovers as you explore.")
                )
            } else {
                List {
                    Picker("Filter", selection: $viewModel.filter) {
                        Text("All").tag(FavoriteKind?.none)
                        ForEach(FavoriteKind.allCases, id: \.self) { kind in
                            Text(kind.rawValue.capitalized).tag(FavoriteKind?.some(kind))
                        }
                    }
                    .pickerStyle(.segmented)
                    .listRowSeparator(.hidden)

                    ForEach(viewModel.filtered) { favorite in
                        HStack(spacing: 12) {
                            RemoteImage(url: favorite.imageURL)
                                .frame(width: 64, height: 64)
                                .clipShape(RoundedRectangle(cornerRadius: 10))
                            VStack(alignment: .leading, spacing: 3) {
                                Text(favorite.title)
                                    .font(.subheadline.weight(.semibold))
                                    .lineLimit(2)
                                HStack(spacing: 6) {
                                    Text(favorite.category)
                                        .font(.caption2.weight(.medium))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(.indigo.opacity(0.2), in: Capsule())
                                    Text(favorite.dateAdded,
                                         format: .dateTime.month(.abbreviated).day())
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                        .swipeActions {
                            Button(role: .destructive) {
                                Task { await viewModel.remove(favorite) }
                            } label: {
                                Label("Remove", systemImage: "trash")
                            }
                        }
                    }
                }
                .listStyle(.plain)
            }
        }
        .navigationTitle("Favorites")
        .task {
            await viewModel.load()
        }
        .refreshable {
            await viewModel.load()
        }
    }
}
