//
//  HomeScreen.swift
//  Tracker
//
//  Created by Philip Zakharov on 17.05.2026.
//

import SwiftUI

enum TrackedMediaFilter: CaseIterable, Hashable, Identifiable {
    case all
    case movies
    case series

    var id: Self { self }

    var title: String {
        switch self {
        case .all: "All"
        case .movies: "Movies"
        case .series: "Series"
        }
    }

    func matches(_ kind: TrackedMediaKind) -> Bool {
        switch (self, kind) {
        case (.all, _), (.movies, .movie), (.series, .series):
            true
        case (.movies, .series), (.series, .movie):
            false
        }
    }
}

struct TrackedMediaFilterMenu: View {
    @Binding var selection: TrackedMediaFilter

    var body: some View {
        Menu {
            ForEach(TrackedMediaFilter.allCases) { filter in
                Button {
                    selection = filter
                } label: {
                    if selection == filter {
                        Label(filter.title, systemImage: "checkmark")
                    } else {
                        Text(filter.title)
                    }
                }
            }
        } label: {
            Image(systemName: selection == .all
                ? "line.3.horizontal.decrease.circle"
                : "line.3.horizontal.decrease.circle.fill")
            .accessibilityLabel("Media filter: \(selection.title)")
        }
    }
}

struct HomeScreen: View {
    @Environment(NetworkingManager.self) private var networking
    @Environment(SQLiteTrackingRepository.self) private var tracking
    @Environment(CloudRestoreCoordinator.self) private var cloudRestoreCoordinator

    @AppStorage(MovieAvailabilityPreference.storageKey) private var movieAvailabilityPreference = MovieAvailabilityPreference.theatrical.rawValue
    @State private var selectedMovie: SelectedMovie?
    @State private var selectedSeries: SelectedSeries?
    @State private var isUpcomingDetailsPresented = false
    @State private var mediaFilter: TrackedMediaFilter = .all

    private let imageURLBuilder = TMDBImageURLBuilder()

    var body: some View {
        let _ = movieAvailabilityPreference
        let snapshot = tracking.homeSnapshot()
        let upcomingItems = upcomingItems(snapshot)
        let availableItems = availableItems(snapshot)

        Group {
            if cloudRestoreCoordinator.isRestoring {
                VStack(spacing: 12) {
                    ProgressView()
                    Text("Syncing with iCloud…")
                        .foregroundStyle(.secondary)
                }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if snapshot.isEmpty {
                ContentUnavailableView(
                    "No tracked titles",
                    systemImage: "film.stack",
                    description: Text("Follow movies and series from details to build your watchlist.")
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .safeAreaPadding()
            } else if upcomingItems.isEmpty && availableItems.isEmpty {
                ContentUnavailableView(
                    emptyStateTitle,
                    systemImage: emptyStateSystemImage,
                    description: Text(emptyStateDescription)
                )
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .safeAreaPadding()
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 32) {
                        if !upcomingItems.isEmpty {
                            HeaderView(
                                title: "Upcoming",
                                isChevronHidden: false,
                                titleAction: {
                                    isUpcomingDetailsPresented = true
                                }
                            ) {
                                upcomingContent(upcomingItems)
                            }
                        }

                        if !availableItems.isEmpty {
                            HeaderView(title: "Available") {
                                availableContent(availableItems)
                            }
                        }
                    }
                    .safeAreaPadding()
                }
            }
        }

        .navigationDestination(item: $selectedMovie) { movie in
            MovieDetailsScreen(movieId: movie.id)
        }
        .navigationDestination(item: $selectedSeries) { series in
            SeriesDetailsScreen(seriesId: series.id)
        }
        .navigationDestination(isPresented: $isUpcomingDetailsPresented) {
            UpcomingDetailsScreen(snapshot: snapshot, mediaFilter: mediaFilter)
        }
        .navigationTitle("Home")
        .toolbarTitleDisplayMode(.inlineLarge)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                TrackedMediaFilterMenu(selection: $mediaFilter)
            }
        }
        .task(id: cloudRestoreCoordinator.isRestoring) {
            guard !cloudRestoreCoordinator.isRestoring else {
                return
            }

            await TrackingRefreshService(
                repository: tracking,
                networking: networking
            )
            .refreshIfNeeded()
        }
    }
}

private extension HomeScreen {
    var isWaitingForDigitalReleaseDate: Bool {
        mediaFilter == .movies && MovieAvailabilityPreference.current == .digital
    }

    var emptyStateTitle: String {
        isWaitingForDigitalReleaseDate
            ? "No digital release date yet"
            : "No \(mediaFilter.title.lowercased()) to show"
    }

    var emptyStateDescription: String {
        isWaitingForDigitalReleaseDate
            ? "Movies will appear here when their digital release date is announced."
            : "Try a different media type to see your tracked titles."
    }

    var emptyStateSystemImage: String {
        mediaFilter == .movies ? "film" : "sparkles.tv"
    }

    @ViewBuilder
    func upcomingContent(_ items: [UpcomingHomeItem]) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack {
                ForEach(items) { item in
                    upcomingCard(item)
                }
            }
        }
        .scrollClipDisabled()
    }

    func upcomingItems(_ snapshot: HomeTrackingSnapshot) -> [UpcomingHomeItem] {
        let movies: [UpcomingHomeItem] = snapshot.upcomingMovies.map { movie -> UpcomingHomeItem in
            let effectiveReleaseDate = MovieAvailabilityPolicy().effectiveReleaseDate(
                theatricalReleaseDate: movie.snapshot.releaseDate,
                digitalReleaseDate: movie.snapshot.digitalReleaseDate,
                preference: MovieAvailabilityPreference.current
            )

            return UpcomingHomeItem(
                id: movie.id.id,
                title: movie.snapshot.title,
                imageURL: imageURL(for: movie),
                metadata: metadata(for: movie),
                date: effectiveReleaseDate,
                mediaID: movie.id
            )
        }
        let series: [UpcomingHomeItem] = snapshot.upcomingSeries.map { series -> UpcomingHomeItem in
            return UpcomingHomeItem(
                id: series.id.id,
                title: series.title,
                imageURL: imageURL(for: series),
                metadata: upcomingMetadata(for: series),
                date: series.nextAirDate,
                mediaID: series.id
            )
        }

        return (movies + series)
            .filter { mediaFilter.matches($0.mediaID.kind) }
            .sorted(by: isUpcomingItemOrderedChronologically)
    }

    func isUpcomingItemOrderedChronologically(_ lhs: UpcomingHomeItem, _ rhs: UpcomingHomeItem) -> Bool {
        if lhs.date != rhs.date {
            return (lhs.date ?? .distantFuture) < (rhs.date ?? .distantFuture)
        }

        return lhs.title < rhs.title
    }

    func upcomingCard(_ item: UpcomingHomeItem) -> some View {
        UpcomingCard(
            imageUrl: item.imageURL,
            title: item.title,
            metadata: item.metadata,
            badge: badge(for: item.date)
        ) {
            switch item.mediaID.kind {
            case .movie:
                selectedMovie = SelectedMovie(id: item.mediaID.tmdbID)
            case .series:
                selectedSeries = SelectedSeries(id: item.mediaID.tmdbID)
            }
        }
    }

    @ViewBuilder
    func availableContent(_ items: [AvailableHomeItem]) -> some View {
        LazyVStack(spacing: 20) {
            ForEach(items) { item in
                availableCard(item)
                    .transition(.opacity)
            }
        }
    }

    @ViewBuilder
    func availableCard(_ item: AvailableHomeItem) -> some View {
        switch item {
        case .movie(let movie):
            MovieCard(
                imageUrl: imageURL(for: movie),
                title: movie.snapshot.title,
                metadata: metadata(for: movie),
                isSelected: movie.isWatched,
                openDetails: {
                    selectedMovie = SelectedMovie(id: movie.id.tmdbID)
                },
                toggleSelection: {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        tracking.markWatched(movie.id)
                    }
                }
            )
        case .series(let series):
            SeriesCard(
                imageUrl: imageURL(for: series),
                item: series,
                openDetails: {
                    selectedSeries = SelectedSeries(id: series.id.tmdbID)
                },
                markEpisodeWatched: { episode in
                    withAnimation(.easeInOut(duration: 0.2)) {
                        tracking.setEpisodeWatched(episode.id, in: series.id)
                    }
                }
            )
        }
    }

    func availableItems(_ snapshot: HomeTrackingSnapshot) -> [AvailableHomeItem] {
        let movies = snapshot.availableMovies.map(AvailableHomeItem.movie)
        let series = snapshot.availableSeries.map(AvailableHomeItem.series)
        return (movies + series)
            .filter { mediaFilter.matches($0.mediaID.kind) }
            .sorted(by: isAvailableItemOrdered)
    }

    func isAvailableItemOrdered(_ lhs: AvailableHomeItem, _ rhs: AvailableHomeItem) -> Bool {
        if lhs.lastActivityAt != rhs.lastActivityAt {
            return lhs.lastActivityAt > rhs.lastActivityAt
        }

        return lhs.title < rhs.title
    }

    func metadata(for record: TrackedMovieRecord) -> String? {
        var components = ["Movie"]
        let effectiveReleaseDate = MovieAvailabilityPolicy().effectiveReleaseDate(
            theatricalReleaseDate: record.snapshot.releaseDate,
            digitalReleaseDate: record.snapshot.digitalReleaseDate,
            preference: MovieAvailabilityPreference.current
        )

        if let year = effectiveReleaseDate.map({ Calendar.current.component(.year, from: $0) }) {
            components.append(String(year))
        }

        if let genre = record.snapshot.genres.first?.name, !genre.isEmpty {
            components.append(genre)
        }

        return components.joined(separator: " • ")
    }

    func metadata(for item: SeriesHomeItem) -> String? {
        if let nextAvailableEpisode = item.nextAvailableEpisode {
            return "\(nextAvailableEpisode.episodeCode) • Series"
        }

        if let nextAirDate = item.nextAirDate {
            return "\(nextAirDate.formatted(date: .abbreviated, time: .omitted)) • Series"
        }

        return "Series"
    }

    func upcomingMetadata(for item: SeriesHomeItem) -> String? {
        if let nextUpcomingEpisode = item.nextUpcomingEpisode {
            return "\(nextUpcomingEpisode.episodeCode) • Series"
        }

        if let nextAirDate = item.nextAirDate {
            return "\(nextAirDate.formatted(date: .abbreviated, time: .omitted)) • Series"
        }

        return "Series"
    }

    func badge(for date: Date?) -> String? {
        guard let date else {
            return MovieAvailabilityPreference.current == .digital
                ? "Digital release TBA"
                : "Upcoming"
        }

        let days = Calendar.current.dateComponents(
            [.day],
            from: Calendar.current.startOfDay(for: Date()),
            to: Calendar.current.startOfDay(for: date)
        ).day ?? 0

        return "\(days) days"
    }

    func imageURL(for record: TrackedMovieRecord) -> URL? {
        imageURLBuilder.url(
            path: record.snapshot.backdropPath ?? record.snapshot.posterPath,
            width: .backdrop
        )
    }

    func imageURL(for item: SeriesHomeItem) -> URL? {
        imageURLBuilder.url(
            path: item.backdropPath ?? item.posterPath,
            width: .backdrop
        )
    }
}

private struct SelectedMovie: Identifiable, Hashable {
    let id: Int
}

private struct SelectedSeries: Identifiable, Hashable {
    let id: Int
}

private struct UpcomingHomeItem: Identifiable, Hashable {
    let id: String
    let title: String
    let imageURL: URL?
    let metadata: String?
    let date: Date?
    let mediaID: TrackedMediaID
}

private enum AvailableHomeItem: Identifiable {
    case movie(TrackedMovieRecord)
    case series(SeriesHomeItem)

    var id: String {
        switch self {
        case .movie(let movie):
            movie.id.id
        case .series(let series):
            series.id.id
        }
    }

    var mediaID: TrackedMediaID {
        switch self {
        case .movie(let movie):
            movie.id
        case .series(let series):
            series.id
        }
    }

    var title: String {
        switch self {
        case .movie(let movie):
            movie.snapshot.title
        case .series(let series):
            series.title
        }
    }

    var lastActivityAt: Date {
        switch self {
        case .movie(let movie):
            movie.createdAt
        case .series(let series):
            max(series.createdAt, series.lastEpisodeMarkedAt ?? .distantPast)
        }
    }
}

#Preview {
    HomeScreen()
        .environment(NetworkingManager(service: MockTMDBNetworkingService()))
        .environment(SQLiteTrackingRepository(database: TrackingDatabase.previewDatabase()))
}
