//
//  SeriesTrackingSnapshotMapper.swift
//  Tracker
//
//  Created by Philip Zakharov on 01.06.2026.
//

import Foundation

struct SeriesTrackingPayload {
    let snapshot: TrackedSeriesSnapshot
    let seasons: [TrackedSeasonMetadata]
    let episodes: [TrackedEpisodeMetadata]
}

struct SeriesTrackingSnapshotMapper {
    private let dateParser: TMDBDateParser
    private let refreshInterval: TimeInterval

    init(dateParser: TMDBDateParser = TMDBDateParser(),
         refreshInterval: TimeInterval = 60 * 60 * 24) {
        self.dateParser = dateParser
        self.refreshInterval = refreshInterval
    }

    func map(details: TMDBSeriesDetailsResponse,
             seasonDetails: [TMDBSeriesSeasonsDetailsResponse],
             now: Date = Date()) -> SeriesTrackingPayload {
        let seriesID = TrackedMediaID.series(details.id)
        let snapshot = TrackedSeriesSnapshot(
            tmdbID: details.id,
            title: details.name ?? details.originalName ?? "Untitled",
            posterPath: details.posterPath,
            backdropPath: details.backdropPath,
            firstAirDate: dateParser.date(from: details.firstAirDate),
            lastAirDate: dateParser.date(from: details.lastAirDate),
            tmdbStatus: details.status,
            isInProduction: details.inProduction,
            numberOfEpisodes: details.numberOfEpisodes,
            numberOfSeasons: details.numberOfSeasons,
            nextEpisode: details.nextEpisodeToAir.map { episodeMetadata($0, seriesID: seriesID) },
            lastEpisode: details.lastEpisodeToAir.map { episodeMetadata($0, seriesID: seriesID) },
            lastRefreshedAt: now,
            nextRefreshAt: now.addingTimeInterval(refreshInterval)
        )
        let regularSeasonDetails = seasonDetails.filter { ($0.seasonNumber ?? 0) > 0 }
        let seasons = regularSeasonDetails.map { seasonMetadata($0, seriesID: seriesID) }
        let episodes = regularSeasonDetails.flatMap { season in
            season.episodes?.compactMap {
                episodeMetadata($0, fallbackSeasonNumber: season.seasonNumber, seriesID: seriesID)
            } ?? []
        }

        return SeriesTrackingPayload(snapshot: snapshot, seasons: seasons, episodes: episodes)
    }

    private func seasonMetadata(_ response: TMDBSeriesSeasonsDetailsResponse,
                                seriesID: TrackedMediaID) -> TrackedSeasonMetadata {
        let seasonNumber = response.seasonNumber ?? 0

        return TrackedSeasonMetadata(
            id: response.id,
            seriesID: seriesID,
            seasonNumber: seasonNumber,
            title: response.name ?? "Season \(seasonNumber)",
            airDate: dateParser.date(from: response.airDate),
            episodeCount: response.episodes?.count
        )
    }

    private func episodeMetadata(_ response: TMDBEpisodeResponse,
                                 fallbackSeasonNumber: Int?,
                                 seriesID: TrackedMediaID) -> TrackedEpisodeMetadata? {
        guard let seasonNumber = response.seasonNumber ?? fallbackSeasonNumber,
              seasonNumber > 0 else {
            return nil
        }

        return TrackedEpisodeMetadata(
            id: response.id,
            seriesID: seriesID,
            seasonNumber: seasonNumber,
            episodeNumber: response.episodeNumber ?? 0,
            title: response.name ?? "Episode \(response.episodeNumber ?? 0)",
            airDate: dateParser.date(from: response.airDate),
            stillPath: response.stillPath,
            runtime: response.runtime
        )
    }

    private func episodeMetadata(_ response: TMDBLastEpisodeToAirResponse,
                                 seriesID: TrackedMediaID) -> TrackedEpisodeMetadata {
        let episodeNumber = response.episodeNumber ?? 0
        let seasonNumber = response.seasonNumber ?? 0

        return TrackedEpisodeMetadata(
            id: response.id,
            seriesID: seriesID,
            seasonNumber: seasonNumber,
            episodeNumber: episodeNumber,
            title: response.name ?? "Episode \(episodeNumber)",
            airDate: dateParser.date(from: response.airDate),
            stillPath: response.stillPath,
            runtime: response.runtime
        )
    }
}
