//
//  ProfileMediaListScreen.swift
//  Tracker
//
//  Created by Philip Zakharov on 20.06.2026.
//

import SwiftUI

enum ProfileDestination: Hashable {
    case following
    case watching
    case paused
    case watched
    case dropped

    var title: String {
        switch self {
        case .following: "Following"
        case .watching: "Watching"
        case .paused: "Paused"
        case .watched: "Watched"
        case .dropped: "Dropped"
        }
    }

    func count(in snapshot: ProfileTrackingSnapshot) -> Int {
        movies(in: snapshot).count + series(in: snapshot).count
    }

    func movies(in snapshot: ProfileTrackingSnapshot) -> [TrackedMovieRecord] {
        snapshot.movies.filter { record in
            switch self {
            case .following:
                record.isFollowing
            case .watched:
                record.isFollowing && record.isWatched
            case .watching, .paused, .dropped:
                false
            }
        }
    }

    func series(in snapshot: ProfileTrackingSnapshot) -> [TrackedSeriesRecord] {
        snapshot.series.filter { record in
            switch self {
            case .following:
                record.isFollowing
            case .watching:
                record.userState == .watching && !record.isFullyWatched
            case .paused:
                record.userState == .paused
            case .watched:
                record.isFollowing && record.isFullyWatched
            case .dropped:
                record.userState == .dropped
            }
        }
    }
}

struct ProfileMediaListScreen: View {
    @Environment(SQLiteTrackingRepository.self) private var tracking
    @State private var mediaFilter: TrackedMediaFilter = .all
    @State private var selectedMedia: TrackedMediaID?

    let destination: ProfileDestination

    private let imageURLBuilder = TMDBImageURLBuilder()

    var body: some View {
        let snapshot = tracking.profileSnapshot()
        let mediaItems = items(filter: activeMediaFilter, snapshot: snapshot)

        Group {
            if mediaItems.isEmpty {
                emptyState(filter: activeMediaFilter)
            } else {
                ScrollView {
                    LazyVStack(spacing: 20) {
                        ForEach(mediaItems) { item in
                            MediaListCard(
                                imageURL: item.imageURL,
                                title: item.title,
                                metadata: item.metadata,
                                badge: nil,
                                placeholderSystemImage: item.mediaID.kind == .movie ? "film" : "sparkles.tv"
                            ) {
                                selectedMedia = item.mediaID
                            }
                        }
                    }
                    .safeAreaPadding()
                }
            }
        }
        .navigationTitle(destination.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if destination.supportsMediaFilter {
                ToolbarItem(placement: .topBarTrailing) {
                    TrackedMediaFilterMenu(selection: $mediaFilter)
                }
            }
        }
        .navigationDestination(item: $selectedMedia) { mediaID in
            switch mediaID.kind {
            case .movie:
                MovieDetailsScreen(movieId: mediaID.tmdbID)
            case .series:
                SeriesDetailsScreen(seriesId: mediaID.tmdbID)
            }
        }
    }
}

private extension ProfileMediaListScreen {
    var activeMediaFilter: TrackedMediaFilter {
        destination.supportsMediaFilter ? mediaFilter : .series
    }

    func items(filter: TrackedMediaFilter, snapshot: ProfileTrackingSnapshot) -> [ProfileMediaItem] {
        let movies = filter.matches(.movie) ? destination.movies(in: snapshot).map(movieItem) : []
        let series = filter.matches(.series) ? destination.series(in: snapshot).map(seriesItem) : []

        return (movies + series).sorted {
            $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending
        }
    }

    func emptyState(filter: TrackedMediaFilter) -> some View {
        ContentUnavailableView(
            destination.emptyStateTitle(filter: filter),
            systemImage: destination.emptyStateSystemImage(filter: filter)
        )
    }

    func movieItem(_ record: TrackedMovieRecord) -> ProfileMediaItem {
        ProfileMediaItem(
            title: record.snapshot.title,
            metadata: movieMetadata(record),
            imageURL: imageURLBuilder.url(
                path: record.snapshot.backdropPath ?? record.snapshot.posterPath,
                width: .backdrop
            ),
            mediaID: record.id
        )
    }

    func seriesItem(_ record: TrackedSeriesRecord) -> ProfileMediaItem {
        ProfileMediaItem(
            title: record.snapshot.title,
            metadata: seriesMetadata(record),
            imageURL: imageURLBuilder.url(
                path: record.snapshot.backdropPath ?? record.snapshot.posterPath,
                width: .backdrop
            ),
            mediaID: record.id
        )
    }

    func movieMetadata(_ record: TrackedMovieRecord) -> String {
        guard let releaseDate = record.snapshot.releaseDate else {
            return "Movie"
        }
        return "\(releaseDate.formatted(.dateTime.year())) • Movie"
    }

    func seriesMetadata(_ record: TrackedSeriesRecord) -> String {
        guard let firstAirDate = record.snapshot.firstAirDate else {
            return "Series"
        }
        return "\(firstAirDate.formatted(.dateTime.year())) • Series"
    }

}

private extension ProfileDestination {
    var supportsMediaFilter: Bool {
        switch self {
        case .following, .watched, .dropped:
            true
        case .watching, .paused:
            false
        }
    }

    func emptyStateTitle(filter: TrackedMediaFilter) -> String {
        switch self {
        case .following:
            switch filter {
            case .all: "No followed titles"
            case .movies: "No followed movies"
            case .series: "No followed series"
            }
        case .watching:
            "Nothing currently watching"
        case .paused:
            "No paused TV"
        case .watched:
            switch filter {
            case .all: "No watched titles"
            case .movies: "No watched movies"
            case .series: "No watched series"
            }
        case .dropped:
            switch filter {
            case .all: "No dropped titles"
            case .movies: "No dropped movies"
            case .series: "No dropped series"
            }
        }
    }

    func emptyStateSystemImage(filter: TrackedMediaFilter) -> String {
        switch filter {
        case .movies:
            "film"
        case .all, .series:
            "sparkles.tv"
        }
    }
}

private struct ProfileMediaItem: Identifiable {
    var id: TrackedMediaID { mediaID }

    let title: String
    let metadata: String
    let imageURL: URL?
    let mediaID: TrackedMediaID
}

#Preview {
    NavigationStack {
        ProfileMediaListScreen(destination: .following)
    }
    .environment(SQLiteTrackingRepository(database: TrackingDatabase.previewDatabase()))
}
