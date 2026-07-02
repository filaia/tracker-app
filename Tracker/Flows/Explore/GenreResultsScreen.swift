//
//  GenreResultsScreen.swift
//  Tracker
//
//  Created by Philip Zakharov on 21.05.2026.
//

import SwiftUI

struct GenreResultsScreen: View {
    @Environment(NetworkingManager.self) private var networking

    let genre: GenreCategory

    @State private var selectedKind: ExploreMediaKind
    @State private var items: [ExploreItem] = []
    @State private var loadingState: ExploreLoadingState = .initial
    @State private var currentPage = 1
    @State private var totalPages = 1
    @State private var totalResults = 0

    init(genre: GenreCategory) {
        self.genre = genre
        _selectedKind = State(initialValue: genre.defaultKind)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                if genre.supportsPicker {
                    Picker("Media Type", selection: $selectedKind) {
                        ForEach(genre.supportedKinds) { kind in
                            Text(kind.title).tag(kind)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(.horizontal)
                }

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
        .navigationTitle(genre.title)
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

    private let columns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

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
                    description: Text("No \(selectedKind.title.lowercased()) found for this genre.")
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
            return try await networking.discoverMovies(genreIDs: genre.movieGenreIDs, page: page)
        case .tv:
            return try await networking.discoverTVs(genreIDs: genre.tvGenreIDs, page: page)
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

private extension GenreCategory {
    var supportedKinds: [ExploreMediaKind] {
        var kinds: [ExploreMediaKind] = []
        if movieGenreIDs.isEmpty == false {
            kinds.append(.movies)
        }
        if tvGenreIDs.isEmpty == false {
            kinds.append(.tv)
        }
        return kinds
    }

    var defaultKind: ExploreMediaKind {
        supportedKinds.first ?? .movies
    }

    var supportsPicker: Bool {
        supportedKinds.count > 1
    }
}
