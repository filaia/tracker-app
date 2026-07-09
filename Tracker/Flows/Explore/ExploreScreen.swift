//
//  ExploreScreen.swift
//  Tracker
//
//  Created by Philip Zakharov on 17.05.2026.
//

import SwiftUI

struct ExploreScreen: View {
    @Environment(NetworkingManager.self) private var networking
    @State private var trendingItems: [ExploreItem] = []
    @State private var searchState = ExploreSearchState()
    @State private var query = ""

    private var genres = GenreCategory.exploreGenres
    
    var body: some View {
        ScrollView {
            if trimmedQuery.isEmpty {
                ExploreLandingContent(
                    trendingItems: trendingItems,
                    genres: genres
                )
            } else {
                ExploreSearchScreen(
                    query: query,
                    state: $searchState
                )
            }
        }
        .searchable(
            text: $query,
            placement: .navigationBarDrawer(displayMode: .always),
            prompt: "Movies, TV, people"
        )
        .scrollDismissesKeyboard(.interactively)
        .task {
            guard trendingItems.isEmpty else { return }
            await loadTrending()
        }
        .navigationTitle("Search")
        .toolbarTitleDisplayMode(.inlineLarge)
    }
    
    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func loadTrending() async {
        do {
            let response = try await networking.fetchTrendingAll(window: .week, page: 1)
            trendingItems = ExploreMapper().mapTrending(response)
        } catch {
            
        }
    }
}

private struct ExploreLandingContent: View {
    let trendingItems: [ExploreItem]
    let genres: [GenreCategory]

    @State private var isTrendingScreenPresented = false

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            HeaderView(title: "Genres") {
                genreChips
            }

            HeaderView(
                title: "New & Trending",
                isChevronHidden: false,
                titleAction: {
                    isTrendingScreenPresented = true
                }
            ) {
                ScrollView(.horizontal, showsIndicators: false) {
                    LazyHStack(spacing: 16) {
                        if trendingItems.isEmpty {
                            ForEach(0..<20, id: \.self) { _ in
                                RoundedRectangle(cornerRadius: Constants.cornerRadius, style: .continuous)
                                    .fill(Color.gray.opacity(0.15))
                                    .aspectRatio(2 / 3, contentMode: .fit)
                                    .frame(width: 150)
                                    .redacted(reason: .placeholder)
                                    .allowsHitTesting(false)
                            }
                        } else {
                            ForEach(trendingItems) { item in
                                trendingRow(for: item)
                            }
                        }
                    }
                }
            }
            .navigationDestination(isPresented: $isTrendingScreenPresented) {
                TrendingScreen()
            }

            WatchProvidersSection()
        }
        .safeAreaPadding()
    }

    private var genreChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            ChipsView {
                ForEach(genres) { genre in
                    NavigationLink {
                        GenreResultsScreen(genre: genre)
                    } label: {
                        GenreCategoryChip(genre: genre)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 2)
        }
    }

    @ViewBuilder
    private func trendingRow(for item: ExploreItem) -> some View {
        let row = EntityRow(
            url: item.imageURL,
            title: item.title
        )
        .frame(width: 150)

        switch item.destination {
        case .movie(let id):
            NavigationLink {
                MovieDetailsScreen(movieId: id)
            } label: {
                row
            }
            .buttonStyle(.plain)

        case .series(let id):
            NavigationLink {
                SeriesDetailsScreen(seriesId: id)
            } label: {
                row
            }
            .buttonStyle(.plain)

        case .person(let id):
            NavigationLink {
                PersonDetailsScreen(personId: id)
            } label: {
                row
            }
            .buttonStyle(.plain)

        case .none:
            row
        }
    }
}

private struct WatchProvidersSection: View {
    private let providers = WatchProvider.featuredProviders
    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible())
    ]

    var body: some View {
        HeaderView(title: "Streaming Services") {
            LazyVGrid(columns: columns, spacing: 12) {
                ForEach(providers) { provider in
                    NavigationLink {
                        WatchProviderResultsScreen(provider: provider)
                    } label: {
                        WatchProviderCard(provider: provider)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}

private struct WatchProviderCard: View {
    let provider: WatchProvider

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(provider.title)
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)
                .lineLimit(2)
                .minimumScaleFactor(0.74)

            Spacer(minLength: 0)
        }
        .padding(16)
        .frame(maxWidth: .infinity, minHeight: 118, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [provider.startColor, provider.endColor],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
    }
}

private struct WatchProvider: Identifiable {
    let id: String
    let title: String
    let tmdbProviderID: Int
    let startColor: Color
    let endColor: Color

    static let featuredProviders: [WatchProvider] = [
        WatchProvider(
            id: "netflix",
            title: "Netflix",
            tmdbProviderID: 8,
            startColor: .red,
            endColor: .pink
        ),
        WatchProvider(
            id: "prime-video",
            title: "Prime Video",
            tmdbProviderID: 9,
            startColor: .blue,
            endColor: .cyan
        ),
        WatchProvider(
            id: "disney-plus",
            title: "Disney+",
            tmdbProviderID: 337,
            startColor: .indigo,
            endColor: .blue
        ),
        WatchProvider(
            id: "hbo-max",
            title: "HBO Max",
            tmdbProviderID: 1899,
            startColor: .black,
            endColor: .gray
        ),
        WatchProvider(
            id: "apple-tv-plus",
            title: "Apple TV+",
            tmdbProviderID: 350,
            startColor: .gray,
            endColor: .black
        ),
        WatchProvider(
            id: "hulu",
            title: "Hulu",
            tmdbProviderID: 15,
            startColor: .green,
            endColor: .mint
        ),
    ]
}

private struct WatchProviderResultsScreen: View {
    @Environment(NetworkingManager.self) private var networking

    let provider: WatchProvider

    @State private var selectedKind: ExploreMediaKind = .movies
    @State private var items: [ExploreItem] = []
    @State private var loadingState: ExploreLoadingState = .initial
    @State private var currentPage = 1
    @State private var totalPages = 1
    @State private var totalResults = 0

    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Picker("Media Type", selection: $selectedKind) {
                    ForEach(ExploreMediaKind.allCases) { kind in
                        Text(kind.title).tag(kind)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)

                LazyVGrid(columns: columns, spacing: 16) {
                    ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                        resultRow(for: item)
                    }
                }
                .padding(.horizontal)
            }
            .padding(.vertical)
        }
        .overlay(alignment: .bottom) {
            loadingOverlay
        }
        .navigationTitle(provider.title)
        .navigationBarTitleDisplayMode(.inline)
        .onChange(of: selectedKind) { _, _ in
            Task {
                await loadInitialPage()
            }
        }
        .onTriggerLoadAt(triggerDistance: 300) {
            Task {
                await fetchMore()
            }
        }
        .task {
            guard loadingState == .initial else { return }
            await loadInitialPage()
        }
    }

    @ViewBuilder
    private var loadingOverlay: some View {
        switch loadingState {
        case .initial, .loading:
            ProgressView()
                .controlSize(.large)
                .frame(maxHeight: .infinity)

        case .loaded:
            if items.isEmpty {
                ContentUnavailableView(
                    "No Results",
                    systemImage: "film",
                    description: Text("No \(selectedKind.title.lowercased()) found for \(provider.title).")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                EmptyView()
            }

        case .loadingMore:
            ProgressView()
                .controlSize(.small)
                .padding()

        case .initialLoadError(let error):
            Text(error)
                .foregroundStyle(.red)
                .font(.title3)
                .padding()

        case .loadMoreError(let error):
            Text(error)
                .foregroundStyle(.red)
                .padding()
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .shadow(radius: 5)
                .padding(.bottom)
        }
    }

    private func loadInitialPage() async {
        items = []
        currentPage = 1
        totalPages = 1
        totalResults = 0
        loadingState = .loading

        do {
            let response = try await fetchPage(page: 1)
            items = ExploreMapper().mapDiscovery(response, fallbackKind: selectedKind)
            currentPage = response.page
            totalPages = response.totalPages
            totalResults = response.totalResults
            loadingState = .loaded
        } catch {
            loadingState = .initialLoadError(error.localizedDescription)
        }
    }

    private func fetchMore() async {
        guard loadingState != .loading else { return }
        guard loadingState != .loadingMore else { return }
        guard items.isEmpty == false else { return }
        guard items.count < totalResults else { return }
        guard currentPage < totalPages else { return }

        loadingState = .loadingMore

        do {
            let nextPage = currentPage + 1
            let response = try await fetchPage(page: nextPage)
            items.append(contentsOf: ExploreMapper().mapDiscovery(response, fallbackKind: selectedKind))
            currentPage = response.page
            totalPages = response.totalPages
            totalResults = response.totalResults
            loadingState = .loaded
        } catch {
            loadingState = .loadMoreError(error.localizedDescription)
        }
    }

    private func fetchPage(page: Int) async throws -> TMDBDiscoveryResponse {
        switch selectedKind {
        case .movies:
            return try await networking.discoverMovies(
                genreIDs: [],
                page: page,
                watchProviderID: provider.tmdbProviderID
            )
        case .tv:
            return try await networking.discoverTVs(
                genreIDs: [],
                page: page,
                watchProviderID: provider.tmdbProviderID
            )
        }
    }

    @ViewBuilder
    private func resultRow(for item: ExploreItem) -> some View {
        let row = EntityRow(
            url: item.imageURL,
            title: item.title
        )

        switch item.destination {
        case .movie(let id):
            NavigationLink {
                MovieDetailsScreen(movieId: id)
            } label: {
                row
            }
            .buttonStyle(.plain)

        case .series(let id):
            NavigationLink {
                SeriesDetailsScreen(seriesId: id)
            } label: {
                row
            }
            .buttonStyle(.plain)

        case .person(let id):
            NavigationLink {
                PersonDetailsScreen(personId: id)
            } label: {
                row
            }
            .buttonStyle(.plain)

        case .none:
            row
        }
    }
}

private struct ChipsView<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        Group(subviews: content) { collection in
            let rows = collection.chunked(5)

            VStack(alignment: .leading, spacing: 10) {
                ForEach(rows.indices, id: \.self) { index in
                    HStack(spacing: 10) {
                        ForEach(rows[index]) { subview in
                            subview
                        }
                    }
                }
            }
        }
    }
}

private extension SubviewsCollection {
    func chunked(_ size: Int) -> [[Subview]] {
        stride(from: 0, to: count, by: size).map { index in
            Array(self[index..<Swift.min(index + size, count)])
        }
    }
}

#Preview {
    NavigationStack {
        ExploreScreen()
            .environment(NetworkingManager(service: MockTMDBNetworkingService()))
    }
}
