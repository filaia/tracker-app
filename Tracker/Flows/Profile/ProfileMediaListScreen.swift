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
    @State private var selectedKind: ExploreMediaKind = .movies
    @State private var selectedMedia: TrackedMediaID?

    let destination: ProfileDestination

    private let imageURLBuilder = TMDBImageURLBuilder()

    var body: some View {
        let snapshot = tracking.profileSnapshot()
        let kinds = supportedKinds(in: snapshot)
        let kind = effectiveKind(supportedKinds: kinds)
        let mediaItems = items(kind: kind, snapshot: snapshot)

        Group {
            if kinds.isEmpty {
                emptyState(kind: kind)
            } else {
                ScrollView {
                    VStack(spacing: 16) {
                        if kinds.count > 1 {
                            Picker("Media Type", selection: $selectedKind) {
                                ForEach(kinds) { kind in
                                    Text(kind.title).tag(kind)
                                }
                            }
                            .pickerStyle(.segmented)
                        }

                        if mediaItems.isEmpty {
                            emptyState(kind: kind)
                                .padding(.top, 80)
                        } else {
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
    func items(kind: ExploreMediaKind, snapshot: ProfileTrackingSnapshot) -> [ProfileMediaItem] {
        switch kind {
        case .movies:
            destination.movies(in: snapshot)
                .map(movieItem)
                .sorted {
                    $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending
                }

        case .tv:
            destination.series(in: snapshot)
                .map(seriesItem)
                .sorted {
                    $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending
                }
        }
    }

    func supportedKinds(in snapshot: ProfileTrackingSnapshot) -> [ExploreMediaKind] {
        var kinds: [ExploreMediaKind] = []

        if destination.movies(in: snapshot).isEmpty == false {
            kinds.append(.movies)
        }

        if destination.series(in: snapshot).isEmpty == false {
            kinds.append(.tv)
        }

        return kinds
    }

    func effectiveKind(supportedKinds: [ExploreMediaKind]) -> ExploreMediaKind {
        if supportedKinds.contains(selectedKind) {
            return selectedKind
        }

        return supportedKinds.first ?? selectedKind
    }

    func emptyState(kind: ExploreMediaKind) -> some View {
        ContentUnavailableView(
            destination.emptyStateTitle(kind: kind),
            systemImage: destination.emptyStateSystemImage(kind: kind)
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
    func emptyStateTitle(kind: ExploreMediaKind) -> String {
        switch self {
        case .following:
            switch kind {
            case .movies: "No followed movies"
            case .tv: "No followed TV"
            }
        case .watching:
            "Nothing currently watching"
        case .paused:
            "No paused TV"
        case .watched:
            switch kind {
            case .movies: "No watched movies"
            case .tv: "No watched TV"
            }
        case .dropped:
            "No dropped TV"
        }
    }

    func emptyStateSystemImage(kind: ExploreMediaKind) -> String {
        switch kind {
        case .movies:
            "film"
        case .tv:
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
