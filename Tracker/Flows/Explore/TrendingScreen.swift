//
//  TrendingScreen.swift
//  Tracker
//
//  Created by Philip Zakharov on 31.05.2026.
//

import SwiftUI

struct TrendingScreen: View {
    @Environment(NetworkingManager.self) private var networking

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
            LazyVGrid(columns: columns, spacing: 16) {
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                    resultRow(for: item)
                }
            }
            .padding()
        }
        .overlay(alignment: .bottom) {
            loadingOverlay
        }
        .navigationTitle("New & Trending")
        .navigationBarTitleDisplayMode(.inline)
        .task {
            guard loadingState == .initial else { return }
            await loadInitialPage()
        }
        .onTriggerLoadAt(triggerDistance: 300) {
            Task {
                await fetchMore()
            }
        }
    }
}

private extension TrendingScreen {
    @ViewBuilder
    var loadingOverlay: some View {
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
                    description: Text("No trending titles found.")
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

    func loadInitialPage() async {
        items = []
        currentPage = 1
        totalPages = 1
        totalResults = 0
        loadingState = .loading

        do {
            let response = try await networking.fetchTrendingAll(window: .week, page: 1)
            items = ExploreMapper().mapTrending(response)
            currentPage = response.page
            totalPages = response.totalPages
            totalResults = response.totalResults
            loadingState = .loaded
        } catch {
            loadingState = .initialLoadError(error.localizedDescription)
        }
    }

    func fetchMore() async {
        guard loadingState != .loading else { return }
        guard loadingState != .loadingMore else { return }
        guard items.isEmpty == false else { return }
        guard items.count < totalResults else { return }
        guard currentPage < totalPages else { return }

        loadingState = .loadingMore

        do {
            let nextPage = currentPage + 1
            let response = try await networking.fetchTrendingAll(window: .week, page: nextPage)
            items.append(contentsOf: ExploreMapper().mapTrending(response))
            currentPage = response.page
            totalPages = response.totalPages
            totalResults = response.totalResults
            loadingState = .loaded
        } catch {
            loadingState = .loadMoreError(error.localizedDescription)
        }
    }

    @ViewBuilder
    func resultRow(for item: ExploreItem) -> some View {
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

#Preview {
    NavigationStack {
        TrendingScreen()
            .environment(NetworkingManager(service: MockTMDBNetworkingService()))
    }
}
