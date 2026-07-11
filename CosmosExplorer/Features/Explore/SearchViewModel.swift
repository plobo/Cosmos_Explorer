import Foundation
import Observation

/// Explore tab: universal search with debouncing, cancellation, suggestion
/// chips, and — while the query is empty — a "today in space" home feed
/// whose sections load in parallel with `async let`.
@MainActor
@Observable
final class SearchViewModel {
    // MARK: Search state

    var query: String = "" {
        didSet {
            guard query != oldValue else { return }
            queryChanged()
        }
    }

    private(set) var intent: SearchIntent?
    private(set) var results: [SpaceMedia] = []
    private(set) var isSearching = false
    private(set) var isLoadingMore = false
    private(set) var searchError: String?
    private(set) var suggestions: [String] = []
    private(set) var searchHistory: [String] = []
    private(set) var predictedSearches: [String] = []

    // MARK: Home feed state

    private(set) var apodToday: LoadState<ApodEntry> = .idle
    private(set) var asteroids: LoadState<[NearEarthObject]> = .idle
    private(set) var spaceWeather: LoadState<[SpaceWeatherEvent]> = .idle
    private(set) var recentlyViewed: [RecentItemRecord] = []

    var isShowingHome: Bool {
        query.trimmingCharacters(in: .whitespaces).isEmpty
    }

    // MARK: Dependencies

    private let searchUseCase: UniversalSearchUseCase
    private let hydration: MediaHydrationUseCase
    private let nasa: NASAProvider
    private let interactions: any InteractionRecording
    private let predictor: SearchPredictor
    private let debouncer: Debouncer

    private var searchTask: Task<Void, Never>?
    private var currentPage = 1
    private var totalHits = 0

    init(container: AppContainer) {
        self.searchUseCase = container.searchUseCase
        self.hydration = container.hydrationUseCase
        self.nasa = container.nasa
        self.interactions = container.interactionRepository
        self.predictor = SearchPredictor()
        self.debouncer = Debouncer(delay: .milliseconds(300))
    }

    // MARK: Home feed — parallel independent sections (async let)

    func loadHome() async {
        if case .idle = apodToday { apodToday = .loading }
        if case .idle = asteroids { asteroids = .loading }
        if case .idle = spaceWeather { spaceWeather = .loading }

        async let apodLoad: Void = loadApod()
        async let neoLoad: Void = loadAsteroids()
        async let weatherLoad: Void = loadSpaceWeather()
        async let historyLoad: Void = loadHistory()
        _ = await (apodLoad, neoLoad, weatherLoad, historyLoad)
    }

    func refreshHome() async {
        apodToday = .loading
        asteroids = .loading
        spaceWeather = .loading
        await loadHome()
    }

    private func loadApod() async {
        do {
            apodToday = .loaded(try await nasa.apod.today())
        } catch is CancellationError {
        } catch {
            apodToday = .failed(error.localizedDescription)
        }
    }

    private func loadAsteroids() async {
        do {
            asteroids = .loaded(Array(try await nasa.neoWs.upcomingApproaches().prefix(8)))
        } catch is CancellationError {
        } catch {
            asteroids = .failed(error.localizedDescription)
        }
    }

    private func loadSpaceWeather() async {
        do {
            spaceWeather = .loaded(Array(try await nasa.donki.recentEvents().prefix(8)))
        } catch is CancellationError {
        } catch {
            spaceWeather = .failed(error.localizedDescription)
        }
    }

    private func loadHistory() async {
        let events = (try? await interactions.events(since: nil)) ?? []
        searchHistory = events
            .filter { $0.kind == .search }
            .map(\.subject)
            .uniqued()
        predictedSearches = predictor.predictions(fromHistory: searchHistory)
        recentlyViewed = (try? await interactions.recentlyViewed(limit: 10)) ?? []
    }

    // MARK: Search — debounced, cancellable

    private func queryChanged() {
        suggestions = predictor.suggestions(forPrefix: query, history: searchHistory)
        searchTask?.cancel()

        guard !isShowingHome else {
            results = []
            intent = nil
            searchError = nil
            isSearching = false
            return
        }

        isSearching = true
        Task { [weak self] in
            guard let self else { return }
            await debouncer.schedule { [weak self] in
                await self?.performSearch()
            }
        }
    }

    func submitSearch(_ term: String? = nil) {
        if let term {
            query = term
        }
        searchTask?.cancel()
        Task { await performSearch() }
    }

    private func performSearch() async {
        let term = query.trimmingCharacters(in: .whitespaces)
        guard !term.isEmpty else { return }

        searchTask?.cancel()
        let task = Task { [weak self] in
            guard let self else { return }
            do {
                let response = try await searchUseCase.search(query: term, page: 1)
                try Task.checkCancellation()
                intent = response.intent
                results = response.media.items
                totalHits = response.media.totalHits
                currentPage = 1
                searchError = nil
                isSearching = false

                // Scenario 2: hydrate hi-res URLs via nested task group.
                let hydrated = await hydration.hydrate(response.media.items)
                try Task.checkCancellation()
                if query.trimmingCharacters(in: .whitespaces) == term {
                    results = hydrated
                }
            } catch is CancellationError {
                // superseded by newer keystrokes
            } catch {
                searchError = error.localizedDescription
                results = []
                isSearching = false
            }
        }
        searchTask = task
        await task.value
    }

    func loadMoreIfNeeded(after item: SpaceMedia) {
        guard item.id == results.last?.id,
              results.count < totalHits,
              !isLoadingMore, !isSearching else { return }
        isLoadingMore = true
        let term = query.trimmingCharacters(in: .whitespaces)
        let nextPage = currentPage + 1

        Task { [weak self] in
            guard let self else { return }
            defer { isLoadingMore = false }
            do {
                let response = try await searchUseCase.search(query: term, page: nextPage)
                try Task.checkCancellation()
                guard query.trimmingCharacters(in: .whitespaces) == term else { return }
                results.append(contentsOf: response.media.items)
                currentPage = nextPage
            } catch {
                // Pagination failures are silent; the user can scroll again.
            }
        }
    }
}
