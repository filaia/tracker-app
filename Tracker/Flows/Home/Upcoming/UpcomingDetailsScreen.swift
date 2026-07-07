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

    @State private var selectedMovie: UpcomingSelectedMovie?
    @State private var selectedSeries: UpcomingSelectedSeries?

    private let imageURLBuilder = TMDBImageURLBuilder()
    private let calendar = Calendar.current

    var body: some View {
        ScrollView {
            LazyVStack(spacing: 20) {
                ForEach(upcomingItems) { item in
                    MediaListCard(
                        imageURL: item.imageURL,
                        title: item.title,
                        metadata: item.metadata,
                        badge: item.detailText,
                        placeholderSystemImage: item.mediaID.kind == .movie ? "film" : "sparkles.tv"
                    ) {
                        openDetails(for: item)
                    }
                }
            }
            .safeAreaPadding()
        }
        .navigationTitle("Upcoming")
        .navigationBarTitleDisplayMode(.inline)
        .navigationDestination(item: $selectedMovie) { movie in
            MovieDetailsScreen(movieId: movie.id)
        }
        .navigationDestination(item: $selectedSeries) { series in
            SeriesDetailsScreen(seriesId: series.id)
        }
    }
}

private extension UpcomingDetailsScreen {
    var upcomingItems: [UpcomingDetailItem] {
        (movieItems + seriesEpisodeItems).sorted {
            if $0.date == $1.date {
                return $0.title < $1.title
            }

            return $0.date < $1.date
        }
    }

    var movieItems: [UpcomingDetailItem] {
        snapshot.upcomingMovies.compactMap { movie in
            let releaseDate = MovieAvailabilityPolicy().effectiveReleaseDate(
                theatricalReleaseDate: movie.snapshot.releaseDate,
                digitalReleaseDate: movie.snapshot.digitalReleaseDate,
                preference: MovieAvailabilityPreference.current
            )

            guard let releaseDate else {
                return nil
            }

            return UpcomingDetailItem(
                id: "movie-\(movie.id.tmdbID)",
                title: movie.snapshot.title,
                metadata: "Movie",
                date: releaseDate,
                detailText: releaseDateText(for: releaseDate),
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
                    metadata: "\(episode.episodeCode) • \(episode.title)",
                    date: episode.airDate ?? .distantFuture,
                    detailText: episodeDateText(for: episode),
                    imageURL: imageURL(for: series),
                    mediaID: series.id
                )
            }
        }
    }

    func nextEpisodeItems(for series: SeriesHomeItem) -> [UpcomingDetailItem] {
        guard let episode = series.nextUpcomingEpisode,
              let airDate = episode.airDate else {
            return []
        }

        return [
            UpcomingDetailItem(
                id: "series-\(series.id.tmdbID)-episode-\(episode.id)",
                title: series.title,
                metadata: "\(episode.episodeCode) • \(episode.title)",
                date: airDate,
                detailText: episodeDateText(for: episode),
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

    func releaseDateText(for date: Date) -> String {
        "\(date.formatted(date: .abbreviated, time: .omitted)) • \(daysUntilText(for: date))"
    }

    func episodeDateText(for episode: TrackedEpisodeMetadata) -> String {
        guard let airDate = episode.airDate else {
            return "Date to be announced"
        }

        return "\(airDate.formatted(date: .abbreviated, time: .omitted)) • \(daysUntilText(for: airDate))"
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

private struct UpcomingDetailItem: Identifiable, Hashable {
    let id: String
    let title: String
    let metadata: String
    let date: Date
    let detailText: String
    let imageURL: URL?
    let mediaID: TrackedMediaID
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
