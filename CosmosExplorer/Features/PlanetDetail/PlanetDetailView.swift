import SwiftUI

struct PlanetDetailView: View {
    @State private var viewModel: PlanetDetailViewModel

    init(container: AppContainer, planet: Planet) {
        _viewModel = State(initialValue: PlanetDetailViewModel(planet: planet,
                                                               container: container))
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                factsHeader

                SectionContainer(title: "Overview", state: viewModel.overview) { summary in
                    Text(summary.extract)
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .padding(.horizontal)
                }

                SectionContainer(title: "Images", state: viewModel.images) { media in
                    MediaStrip(items: Array(media.prefix(15)))
                }

                SectionContainer(title: "Videos", state: viewModel.videos) { media in
                    MediaStrip(items: Array(media.prefix(10)))
                }

                if viewModel.planet == .mars {
                    SectionContainer(title: "Latest from Perseverance",
                                     state: viewModel.roverPhotos) { photos in
                        MediaStrip(items: photos.map(\.asSpaceMedia))
                    }
                }

                if viewModel.planet == .earth || viewModel.planet == .moon {
                    SectionContainer(title: "Earth Observatory (EPIC)",
                                     state: viewModel.earthImages) { images in
                        MediaStrip(items: images.map(\.asSpaceMedia))
                    }
                }
            }
            .padding(.vertical)
        }
        .navigationTitle(viewModel.planet.displayName)
        .navigationBarTitleDisplayMode(.large)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    Task { await viewModel.toggleFavorite() }
                } label: {
                    Image(systemName: viewModel.isFavorite ? "heart.fill" : "heart")
                }
            }
        }
        .task {
            await viewModel.load()
        }
    }

    private var factsHeader: some View {
        let facts = viewModel.planet.facts
        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                factTile("Diameter", "\(facts.diameterKm.formatted()) km")
                factTile("Distance", "\(facts.distanceFromSunAU.formatted()) AU")
                factTile("Moons", "\(facts.moons)")
                factTile("Day", facts.dayLength)
                factTile("Year", facts.yearLength)
                factTile("Gravity", facts.gravity)
            }
            .padding(.horizontal)
        }
    }

    private func factTile(_ label: String, _ value: String) -> some View {
        VStack(spacing: 4) {
            Text(label.uppercased())
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.subheadline.weight(.bold))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(.fill.tertiary, in: RoundedRectangle(cornerRadius: 12))
    }
}
