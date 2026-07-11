import SwiftUI

enum AppTab: String, Hashable {
    case gallery, videos, favorites, insights, explore
}

struct RootTabView: View {
    let container: AppContainer

    /// UI-testing/automation hook: `-initialTab videos` selects a tab at
    /// launch (simctl launch arguments surface through UserDefaults).
    @State private var selection: AppTab = {
        UserDefaults.standard.string(forKey: "initialTab")
            .flatMap(AppTab.init(rawValue:)) ?? .gallery
    }()

    var body: some View {
        TabView(selection: $selection) {
            Tab("Gallery", systemImage: "photo.on.rectangle.angled",
                value: AppTab.gallery) {
                NavigationStack {
                    GalleryView(container: container)
                        .withAppRoutes(container: container)
                }
            }
            Tab("Videos", systemImage: "play.rectangle.fill",
                value: AppTab.videos) {
                NavigationStack {
                    VideosView(container: container)
                        .withAppRoutes(container: container)
                }
            }
            Tab("Favorites", systemImage: "heart.fill",
                value: AppTab.favorites) {
                NavigationStack {
                    FavoritesView(container: container)
                        .withAppRoutes(container: container)
                }
            }
            Tab("Insights", systemImage: "chart.xyaxis.line",
                value: AppTab.insights) {
                NavigationStack {
                    InsightsView(container: container)
                        .withAppRoutes(container: container)
                }
            }
            // Search role: docks separately in the Liquid Glass tab bar.
            // Image Lab is reached from any image detail or from Insights,
            // keeping the bar at five destinations with no "More" overflow.
            Tab("Explore", systemImage: "magnifyingglass",
                value: AppTab.explore, role: .search) {
                NavigationStack {
                    SearchView(container: container)
                        .withAppRoutes(container: container)
                }
            }
        }
    }
}

extension View {
    /// Installs the shared typed-route destinations on a NavigationStack.
    func withAppRoutes(container: AppContainer) -> some View {
        navigationDestination(for: AppRoute.self) { route in
            switch route {
            case .planet(let planet):
                PlanetDetailView(container: container, planet: planet)
            case .mission(let mission):
                MissionDetailView(container: container, mission: mission)
            case .media(let media):
                MediaDetailView(container: container, media: media)
            case .imageLab(let media):
                ImageLabView(container: container, media: media)
            }
        }
    }
}
