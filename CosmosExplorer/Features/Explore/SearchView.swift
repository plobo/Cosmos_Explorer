import SwiftUI

struct SearchView: View {
    let container: AppContainer
    @State private var viewModel: SearchViewModel

    init(container: AppContainer) {
        self.container = container
        _viewModel = State(initialValue: SearchViewModel(container: container))
    }

    var body: some View {
        ScrollView {
            if viewModel.isShowingHome {
                homeFeed
            } else {
                searchResults
            }
        }
        .navigationTitle("Explore")
        .searchable(text: $viewModel.query,
                    prompt: "Mars, Apollo 11, James Webb…")
        .searchSuggestions {
            ForEach(viewModel.suggestions, id: \.self) { suggestion in
                Label(suggestion, systemImage: "magnifyingglass")
                    .searchCompletion(suggestion)
            }
        }
        .onSubmit(of: .search) {
            viewModel.submitSearch()
        }
        .task {
            await viewModel.loadHome()
        }
        .refreshable {
            await viewModel.refreshHome()
        }
    }

    // MARK: Home feed

    @ViewBuilder
    private var homeFeed: some View {
        VStack(alignment: .leading, spacing: 24) {
            if !viewModel.predictedSearches.isEmpty {
                suggestionChips(title: "Suggested for you",
                                terms: viewModel.predictedSearches)
            } else {
                suggestionChips(title: "Try searching",
                                terms: ["Mars", "Apollo 11", "James Webb", "ISS", "Perseverance"])
            }

            SectionContainer(title: "Astronomy Picture of the Day",
                             state: viewModel.apodToday) { apod in
                apodCard(apod)
            }

            if !viewModel.recentlyViewed.isEmpty {
                recentlyViewedSection
            }

            SectionContainer(title: "Asteroid Watch", state: viewModel.asteroids) { neos in
                asteroidList(neos)
            }

            SectionContainer(title: "Space Weather", state: viewModel.spaceWeather) { events in
                weatherList(events)
            }
        }
        .padding(.vertical)
    }

    private func suggestionChips(title: String, terms: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.title3.bold())
                .padding(.horizontal)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(terms, id: \.self) { term in
                        Button {
                            viewModel.submitSearch(term)
                        } label: {
                            Text(term)
                                .font(.subheadline.weight(.medium))
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(.indigo.opacity(0.25), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal)
            }
        }
    }

    private func apodCard(_ apod: ApodEntry) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            RemoteImage(url: apod.url, lowResURL: apod.url)
                .frame(height: 220)
                .clipShape(RoundedRectangle(cornerRadius: 16))
            Text(apod.title)
                .font(.headline)
            Text(apod.explanation)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .lineLimit(4)
        }
        .padding(.horizontal)
    }

    private var recentlyViewedSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Recently Viewed")
                .font(.title3.bold())
                .padding(.horizontal)
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 10) {
                    ForEach(viewModel.recentlyViewed) { item in
                        VStack(alignment: .leading, spacing: 4) {
                            RemoteImage(url: item.imageURL)
                                .frame(width: 110, height: 80)
                                .clipShape(RoundedRectangle(cornerRadius: 8))
                            Text(item.title)
                                .font(.caption2)
                                .lineLimit(1)
                                .frame(width: 110, alignment: .leading)
                        }
                    }
                }
                .padding(.horizontal)
            }
        }
    }

    private func asteroidList(_ neos: [NearEarthObject]) -> some View {
        VStack(spacing: 8) {
            ForEach(neos) { neo in
                HStack(spacing: 12) {
                    Image(systemName: neo.isPotentiallyHazardous
                          ? "exclamationmark.triangle.fill" : "circle.hexagongrid.fill")
                        .foregroundStyle(neo.isPotentiallyHazardous ? .orange : .indigo)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(neo.name)
                            .font(.subheadline.weight(.semibold))
                        Text("\(Int(neo.estimatedDiameterMeters)) m · \(String(format: "%.1f", neo.velocityKilometersPerSecond)) km/s · \(neo.closeApproach)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("\(Int(neo.missDistanceKilometers / 1000))k km")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                .padding(10)
                .background(.fill.tertiary, in: RoundedRectangle(cornerRadius: 10))
            }
        }
        .padding(.horizontal)
    }

    private func weatherList(_ events: [SpaceWeatherEvent]) -> some View {
        VStack(spacing: 8) {
            ForEach(events) { event in
                HStack(spacing: 12) {
                    Image(systemName: icon(for: event.kind))
                        .foregroundStyle(.yellow)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(event.kind.rawValue)
                            .font(.subheadline.weight(.semibold))
                        Text(event.detail)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .lineLimit(2)
                    }
                    Spacer()
                    if let time = event.time {
                        Text(time, format: .dateTime.month(.abbreviated).day())
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(10)
                .background(.fill.tertiary, in: RoundedRectangle(cornerRadius: 10))
            }
        }
        .padding(.horizontal)
    }

    private func icon(for kind: SpaceWeatherEvent.Kind) -> String {
        switch kind {
        case .solarFlare: "sun.max.trianglebadge.exclamationmark.fill"
        case .geomagneticStorm: "globe.badge.chevron.backward"
        case .coronalMassEjection: "sun.haze.fill"
        }
    }

    // MARK: Search results

    @ViewBuilder
    private var searchResults: some View {
        VStack(alignment: .leading, spacing: 16) {
            if let intent = viewModel.intent {
                intentCard(intent)
            }

            if let error = viewModel.searchError {
                ErrorStateView(message: error) {
                    viewModel.submitSearch()
                }
            } else if viewModel.isSearching && viewModel.results.isEmpty {
                ForEach(0..<3, id: \.self) { _ in
                    ShimmerView()
                        .frame(height: 150)
                        .clipShape(RoundedRectangle(cornerRadius: 12))
                        .padding(.horizontal)
                }
            } else {
                MediaGrid(items: viewModel.results) { item in
                    viewModel.loadMoreIfNeeded(after: item)
                }
                if viewModel.isLoadingMore {
                    ProgressView()
                        .frame(maxWidth: .infinity)
                        .padding()
                }
            }
        }
        .padding(.vertical)
    }

    /// Intelligent intent banner: search "Mars" and the app knows you mean
    /// the planet; "Apollo 11" routes to the mission explorer.
    @ViewBuilder
    private func intentCard(_ intent: SearchIntent) -> some View {
        switch intent {
        case .planet(let planet):
            NavigationLink(value: AppRoute.planet(planet)) {
                intentBanner(title: planet.displayName,
                             subtitle: "Open Planet Explorer",
                             systemImage: planet.symbol)
            }
            .buttonStyle(.plain)
        case .mission(let mission):
            NavigationLink(value: AppRoute.mission(mission)) {
                intentBanner(title: mission.name,
                             subtitle: "Open Mission Explorer · \(mission.program)",
                             systemImage: "airplane.departure")
            }
            .buttonStyle(.plain)
        case .rover(let rover):
            NavigationLink(value: AppRoute.planet(.mars)) {
                intentBanner(title: rover.displayName,
                             subtitle: "Mars rover · Open Planet Explorer",
                             systemImage: "car.fill")
            }
            .buttonStyle(.plain)
        case .telescope(let name):
            intentBanner(title: name,
                         subtitle: "Space observatory imagery below",
                         systemImage: "binoculars.fill")
        case .general:
            EmptyView()
        }
    }

    private func intentBanner(title: String, subtitle: String, systemImage: String) -> some View {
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
        .padding(.horizontal)
    }
}
