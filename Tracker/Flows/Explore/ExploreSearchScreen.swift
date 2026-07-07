//
//  ExploreSearchScreen.swift
//  Tracker
//
//  Created by Philip Zakahrov on 25.05.2026.
//

import SwiftUI

struct ExploreSearchScreen: View {
    @Environment(NetworkingManager.self) private var networking

    let query: String

    @Binding var state: ExploreSearchState

    private let resultColumns = [
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16),
        GridItem(.flexible(), spacing: 16)
    ]

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        searchContent
        .padding()
        .overlay(alignment: .bottom) {
            loadingOverlay
        }
        .onSubmit(of: .search, submitSearch)
        .task(id: trimmedQuery) {
            let searchQuery = trimmedQuery

            do {
                guard searchQuery.isEmpty == false else {
                    resetSearchState()
                    return
                }

                try await Task.sleep(for: .seconds(1))
                try Task.checkCancellation()
                await performSearch(query: searchQuery)
            } catch APIError.taskCancellation {
                // ignore
            } catch is CancellationError {
                // ignore
            } catch {
                // ignore
            }
        }
    }

    @ViewBuilder
    private var searchContent: some View {
        if case .initialLoadError(let error) = state.loadingState {
            errorText(error)
                .font(.title3)
                .frame(maxWidth: .infinity, minHeight: 320)
        } else if state.results.isEmpty, state.loadingState == .loaded {
            ContentUnavailableView(
                "No Results",
                systemImage: "magnifyingglass",
                description: Text("Try another search term.")
            )
            .frame(maxWidth: .infinity, minHeight: 320)
        } else {
            LazyVGrid(columns: resultColumns, spacing: 16) {
                ForEach(Array(state.results.enumerated()), id: \.element.id) { index, item in
                    searchRow(for: item)
                        .task {
                            await fetchMoreIfNeeded(currentIndex: index)
                        }
                }
            }
        }
    }

    @ViewBuilder
    private func searchRow(for item: ExploreItem) -> some View {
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

        case .person(let id):
            NavigationLink {
                PersonDetailsScreen(personId: id)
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

        case .none:
            row
        }
    }

    @ViewBuilder
    private var loadingOverlay: some View {
        switch state.loadingState {
        case .initial, .loaded:
            EmptyView()

        case .loading:
            ProgressView()
                .controlSize(.large)
                .frame(maxHeight: .infinity)

        case .loadingMore:
            ProgressView()
                .controlSize(.small)
                .padding()

        case .initialLoadError:
            EmptyView()

        case .loadMoreError(let error):
            errorText(error)
                .padding()
                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .shadow(radius: 5)
                .padding(.horizontal)
                .padding(.bottom)
        }
    }

    private func errorText(_ message: String) -> some View {
        Text(message)
            .foregroundStyle(.red)
            .multilineTextAlignment(.center)
            .lineLimit(nil)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func submitSearch() {
        let searchQuery = trimmedQuery

        Task {
            await performSearch(query: searchQuery, forceReload: true)
        }
    }

    private func performSearch(query searchQuery: String, forceReload: Bool = false) async {
        guard searchQuery.isEmpty == false else { return }
        guard forceReload || state.query != searchQuery || state.hasLoadedCurrentQuery == false else {
            return
        }

        state.query = searchQuery
        state.results = []
        state.currentPage = 1
        state.totalPages = 1
        state.totalResults = 0
        state.loadingState = .loading

        do {
            let response = try await networking.searchMulti(query: searchQuery, page: 1)
            state.results = ExploreMapper().mapSearch(response)
            state.currentPage = response.page
            state.totalPages = response.totalPages
            state.totalResults = response.totalResults
            state.loadingState = .loaded
        } catch APIError.taskCancellation {
            return
        } catch is CancellationError {
            return
        } catch {
            state.results = []
            state.currentPage = 1
            state.totalPages = 1
            state.totalResults = 0
            state.loadingState = .initialLoadError(error.localizedDescription)
        }
    }

    private func fetchMore() async {
        let searchQuery = state.query

        guard searchQuery.isEmpty == false else { return }
        guard state.loadingState != .loading else { return }
        guard state.loadingState != .loadingMore else { return }
        guard state.results.isEmpty == false else { return }
        guard state.results.count < state.totalResults else { return }
        guard state.currentPage < state.totalPages else { return }

        state.loadingState = .loadingMore

        do {
            let nextPage = state.currentPage + 1
            let response = try await networking.searchMulti(query: searchQuery, page: nextPage)
            state.results.append(contentsOf: ExploreMapper().mapSearch(response))
            state.currentPage = response.page
            state.totalPages = response.totalPages
            state.totalResults = response.totalResults
            state.loadingState = .loaded
        } catch APIError.taskCancellation {
            return
        } catch is CancellationError {
            return
        } catch {
            state.loadingState = .loadMoreError(error.localizedDescription)
        }
    }

    private func fetchMoreIfNeeded(currentIndex: Int) async {
        let prefetchThreshold = max(state.results.count - 6, 0)
        guard currentIndex >= prefetchThreshold else {
            return
        }

        await fetchMore()
    }

    private func resetSearchState() {
        state.reset()
    }
}

#Preview {
    NavigationStack {
        ExploreSearchScreen(
            query: "Harry Potter",
            state: .constant(ExploreSearchState())
        )
            .environment(NetworkingManager(service: MockTMDBNetworkingService()))
    }
}
