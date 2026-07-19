//
//  UpcomingDetailsScreen.swift
//  Tracker
//
//  Created by Philip Zakharov on 13.06.2026.
//

import SwiftUI

struct UpcomingDetailsScreen: View {
    @Environment(SQLiteTrackingRepository.self) private var tracking

    let snapshot: HomeTrackingSnapshot

    @State private var mediaFilter: TrackedMediaFilter
    @State private var selectedMovie: UpcomingSelectedMovie?
    @State private var selectedSeries: UpcomingSelectedSeries?

    private let imageURLBuilder = TMDBImageURLBuilder()
    private let calendar = Calendar.current

    init(snapshot: HomeTrackingSnapshot, mediaFilter: TrackedMediaFilter = .all) {
        self.snapshot = snapshot
        _mediaFilter = State(initialValue: mediaFilter)
    }

    var body: some View {
        Group {
            if upcomingGroups.isEmpty {
                ContentUnavailableView(
                    emptyStateTitle,
                    systemImage: emptyStateSystemImage,
                    description: Text(emptyStateDescription)
                )
            } else {
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 28) {
                        ForEach(upcomingGroups) { group in
                            VStack(alignment: .leading, spacing: 12) {
                                UpcomingDaySectionHeader(group: group)

                                LazyVStack(spacing: 16) {
                                    ForEach(group.items) { item in
                                        MediaListCard(
                                            imageURL: item.imageURL,
                                            title: item.title,
                                            metadata: item.metadata,
                                            badge: nil,
                                            placeholderSystemImage: item.mediaID.kind == .movie ? "film" : "sparkles.tv"
                                        ) {
                                            openDetails(for: item)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .safeAreaPadding()
                }
            }
        }
        .navigationTitle("Upcoming")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                TrackedMediaFilterMenu(selection: $mediaFilter)
            }
        }
        .navigationDestination(item: $selectedMovie) { movie in
            MovieDetailsScreen(movieId: movie.id)
        }
        .navigationDestination(item: $selectedSeries) { series in
            SeriesDetailsScreen(seriesId: series.id)
        }
    }
}

private extension UpcomingDetailsScreen {
    var isWaitingForDigitalReleaseDate: Bool {
        mediaFilter == .movies && MovieAvailabilityPreference.current == .digital
    }

    var emptyStateTitle: String {
        isWaitingForDigitalReleaseDate
            ? "No digital release date yet"
            : "No \(mediaFilter.title.lowercased()) upcoming"
    }

    var emptyStateDescription: String {
        isWaitingForDigitalReleaseDate
            ? "Movies will appear here when their digital release date is announced."
            : "Try a different media type to see upcoming releases."
    }

    var emptyStateSystemImage: String {
        mediaFilter == .movies ? "film" : "sparkles.tv"
    }

    var upcomingGroups: [UpcomingDayGroup] {
        Dictionary(grouping: upcomingItems, by: \.day)
            .map { day, items in
                UpcomingDayGroup(
                    day: day,
                    countdownText: countdownText(for: day, itemCount: items.count),
                    items: items.sorted(by: isUpcomingItemOrdered)
                )
            }
            .sorted(by: isUpcomingGroupOrdered)
    }

    var upcomingItems: [UpcomingDetailItem] {
        (movieItems + seriesEpisodeItems)
            .filter { mediaFilter.matches($0.mediaID.kind) }
            .sorted(by: isUpcomingItemOrdered)
    }

    var movieItems: [UpcomingDetailItem] {
        snapshot.upcomingMovies.map { movie in
            let releaseDate = MovieAvailabilityPolicy().effectiveReleaseDate(
                theatricalReleaseDate: movie.snapshot.releaseDate,
                digitalReleaseDate: movie.snapshot.digitalReleaseDate,
                preference: MovieAvailabilityPreference.current
            )

            return UpcomingDetailItem(
                id: "movie-\(movie.id.tmdbID)",
                title: movie.snapshot.title,
                metadata: metadata(for: movie),
                date: releaseDate,
                imageURL: imageURL(for: movie),
                mediaID: movie.id
            )
        }
    }

    var seriesEpisodeItems: [UpcomingDetailItem] {
        snapshot.upcomingSeries.flatMap { series in
            guard let record = tracking.seriesRecord(for: series.id) else {
                return nextEpisodeItems(for: series)
            }

            return futureEpisodes(in: record).map { episode in
                UpcomingDetailItem(
                    id: "series-\(series.id.tmdbID)-episode-\(episode.id)",
                    title: series.title,
                    metadata: metadata(for: episode, in: series),
                    date: episode.airDate,
                    imageURL: imageURL(for: series),
                    mediaID: series.id
                )
            }
        }
    }

    func nextEpisodeItems(for series: SeriesHomeItem) -> [UpcomingDetailItem] {
        guard let episode = series.nextUpcomingEpisode else {
            return []
        }

        return [
            UpcomingDetailItem(
                id: "series-\(series.id.tmdbID)-episode-\(episode.id)",
                title: series.title,
                metadata: metadata(for: episode, in: series),
                date: episode.airDate,
                imageURL: imageURL(for: series),
                mediaID: series.id
            )
        ]
    }

    func futureEpisodes(in record: TrackedSeriesRecord) -> [TrackedEpisodeMetadata] {
        allKnownEpisodes(in: record)
            .filter { episode in
                guard let airDate = episode.airDate else {
                    return false
                }

                return calendar.startOfDay(for: airDate) > calendar.startOfDay(for: Date())
            }
            .sorted {
                guard $0.airDate == $1.airDate else {
                    return ($0.airDate ?? .distantFuture) < ($1.airDate ?? .distantFuture)
                }

                if $0.seasonNumber == $1.seasonNumber {
                    return $0.episodeNumber < $1.episodeNumber
                }

                return $0.seasonNumber < $1.seasonNumber
            }
    }

    func allKnownEpisodes(in record: TrackedSeriesRecord) -> [TrackedEpisodeMetadata] {
        guard let nextEpisode = record.snapshot.nextEpisode else {
            return record.episodes
        }

        if record.episodes.contains(where: { $0.id == nextEpisode.id }) {
            return record.episodes
        }

        return record.episodes + [nextEpisode]
    }

    func openDetails(for item: UpcomingDetailItem) {
        switch item.mediaID.kind {
        case .movie:
            selectedMovie = UpcomingSelectedMovie(id: item.mediaID.tmdbID)
        case .series:
            selectedSeries = UpcomingSelectedSeries(id: item.mediaID.tmdbID)
        }
    }

    func isUpcomingGroupOrdered(_ lhs: UpcomingDayGroup, _ rhs: UpcomingDayGroup) -> Bool {
        switch (lhs.day, rhs.day) {
        case let (lhsDay?, rhsDay?):
            return lhsDay < rhsDay
        case (_?, nil):
            return true
        case (nil, _?):
            return false
        case (nil, nil):
            return false
        }
    }

    func isUpcomingItemOrdered(_ lhs: UpcomingDetailItem, _ rhs: UpcomingDetailItem) -> Bool {
        switch (lhs.date, rhs.date) {
        case let (lhsDate?, rhsDate?) where lhsDate != rhsDate:
            return lhsDate < rhsDate
        case (_?, nil):
            return true
        case (nil, _?):
            return false
        default:
            return lhs.title < rhs.title
        }
    }

    func countdownText(for day: Date?, itemCount _: Int) -> String {
        guard let day else {
            return "TBA"
        }

        return daysUntilText(for: day)
    }

    func metadata(for record: TrackedMovieRecord) -> String {
        var components = ["Movie"]

        if let genre = record.snapshot.genres.first?.name, !genre.isEmpty {
            components.append(genre)
        }

        return components.joined(separator: " • ")
    }

    func metadata(for episode: TrackedEpisodeMetadata, in series: SeriesHomeItem) -> String {
        var components = [episode.episodeCode, episode.title]

        if let genre = series.genres.first?.name, !genre.isEmpty {
            components.append(genre)
        }

        return components.joined(separator: " • ")
    }

    func daysUntilText(for date: Date) -> String {
        let days = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: Date()),
            to: calendar.startOfDay(for: date)
        ).day ?? 0

        if days == 1 {
            return "Tomorrow"
        }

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

private struct UpcomingDayGroup: Identifiable, Hashable {
    let day: Date?
    let countdownText: String
    let items: [UpcomingDetailItem]

    var id: String {
        day.map { String($0.timeIntervalSinceReferenceDate) } ?? "date-tba"
    }

    var title: String {
        guard let day else {
            return "Digital release"
        }

        return day.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated))
    }

    var subtitle: String? {
        guard let day else {
            return nil
        }

        return day.formatted(.dateTime.year())
    }
}

private struct UpcomingDaySectionHeader: View {
    let group: UpcomingDayGroup

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(group.title)
                .font(.title3.weight(.bold))
                .foregroundStyle(.primary)

            if let subtitle = group.subtitle {
                Text(subtitle)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 12)

            Text(group.countdownText)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 2)
    }
}

private struct UpcomingDetailItem: Identifiable, Hashable {
    let id: String
    let title: String
    let metadata: String
    let date: Date?
    let imageURL: URL?
    let mediaID: TrackedMediaID

    var day: Date? {
        date.map { Calendar.current.startOfDay(for: $0) }
    }
}

private struct UpcomingSelectedMovie: Identifiable, Hashable {
    let id: Int
}

private struct UpcomingSelectedSeries: Identifiable, Hashable {
    let id: Int
}

#Preview {
    NavigationStack {
        UpcomingDetailsScreen(snapshot: HomeTrackingSnapshot())
            .environment(SQLiteTrackingRepository(database: TrackingDatabase.previewDatabase()))
    }
}
