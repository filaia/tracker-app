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
    @State private var selectedMedia: TrackedMediaID?

    let destination: ProfileDestination

    private let imageURLBuilder = TMDBImageURLBuilder()

    var body: some View {
        Group {
            if items.isEmpty {
                ContentUnavailableView(
                    destination.emptyStateTitle,
                    systemImage: destination.emptyStateSystemImage
                )
            } else {
                ScrollView {
                    LazyVStack(spacing: 20) {
                        ForEach(items) { item in
                            MediaListCard(
                                imageURL: item.imageURL,
                                title: item.title,
                                metadata: item.metadata,
                                badge: item.badge,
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
    var items: [ProfileMediaItem] {
        let snapshot = tracking.profileSnapshot()
        let movieItems = destination.movies(in: snapshot).map(movieItem)
        let seriesItems = destination.series(in: snapshot).map(seriesItem)

        return (movieItems + seriesItems).sorted {
            $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending
        }
    }

    func movieItem(_ record: TrackedMovieRecord) -> ProfileMediaItem {
        ProfileMediaItem(
            title: record.snapshot.title,
            metadata: movieMetadata(record),
            badge: destination.title,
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
            badge: seriesBadge(record),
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

    func seriesBadge(_ record: TrackedSeriesRecord) -> String {
        guard destination == .watching else {
            return destination.title
        }
        return "\(record.watchedEpisodeIDs.count)/\(record.episodes.count) watched"
    }
}

private extension ProfileDestination {
    var emptyStateTitle: String {
        switch self {
        case .following: "Nothing followed yet"
        case .watching: "Nothing currently watching"
        case .paused: "No paused series"
        case .watched: "Nothing watched yet"
        case .dropped: "No dropped series"
        }
    }

    var emptyStateSystemImage: String {
        switch self {
        case .following: "checkmark.circle"
        case .watching: "play"
        case .paused: "pause.fill"
        case .watched: "checkmark"
        case .dropped: "xmark"
        }
    }
}

private struct ProfileMediaItem: Identifiable {
    var id: TrackedMediaID { mediaID }

    let title: String
    let metadata: String
    let badge: String
    let imageURL: URL?
    let mediaID: TrackedMediaID
}

#Preview {
    NavigationStack {
        ProfileMediaListScreen(destination: .following)
    }
    .environment(SQLiteTrackingRepository(database: TrackingDatabase.previewDatabase()))
}
