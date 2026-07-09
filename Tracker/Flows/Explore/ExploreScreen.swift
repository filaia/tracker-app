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
            .padding(.bottom)
            .navigationDestination(isPresented: $isTrendingScreenPresented) {
                TrendingScreen()
            }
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
