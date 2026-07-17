//
//  SeriesProgressProjector.swift
//  Tracker
//
//  Created by Philip Zakharov on 01.06.2026.
//

import Foundation

struct SeriesProgressProjector {
    private let calendar: Calendar

    init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    func homeItem(record: TrackedSeriesRecord, now: Date) -> SeriesHomeItem {
        let availableEpisodes = sortedEpisodes(record.episodes.filter { isAvailable($0, now: now) })
        let unwatchedAvailableEpisodes = availableEpisodes.filter {
            !record.watchedEpisodeIDs.contains($0.id)
        }
        let watchedEpisodesCount = availableEpisodes.filter {
            record.watchedEpisodeIDs.contains($0.id)
        }.count
        let currentSeasonNumber = unwatchedAvailableEpisodes.first?.seasonNumber
        let remainingEpisodesInCurrentSeason = unwatchedAvailableEpisodes.filter {
            $0.seasonNumber == currentSeasonNumber
        }.count
        let remainingSeasonsCount = record.seasons.filter {
            guard let currentSeasonNumber else { return false }
            return $0.seasonNumber > currentSeasonNumber
        }.count
        let nextUpcomingEpisode = upcomingEpisode(for: record, now: now)
        let availability = availability(
            record: record,
            availableEpisodes: availableEpisodes,
            unwatchedAvailableEpisodes: unwatchedAvailableEpisodes,
            now: now
        )

        return SeriesHomeItem(
            id: record.id,
            title: record.snapshot.title,
            posterPath: record.snapshot.posterPath,
            backdropPath: record.snapshot.backdropPath,
            firstAirDate: record.snapshot.firstAirDate,
            genres: record.snapshot.genres,
            createdAt: record.createdAt,
            lastEpisodeMarkedAt: record.lastEpisodeMarkedAt,
            availability: availability,
            nextAvailableEpisode: unwatchedAvailableEpisodes.first,
            currentSeasonNumber: currentSeasonNumber,
            remainingEpisodesInCurrentSeason: remainingEpisodesInCurrentSeason,
            remainingSeasonsCount: remainingSeasonsCount,
            availableEpisodesCount: unwatchedAvailableEpisodes.count,
            airedEpisodesCount: availableEpisodes.count,
            watchedEpisodesCount: watchedEpisodesCount,
            nextUpcomingEpisode: nextUpcomingEpisode,
            nextAirDate: nextUpcomingEpisode?.airDate
        )
    }

    private func availability(record: TrackedSeriesRecord,
                              availableEpisodes: [TrackedEpisodeMetadata],
                              unwatchedAvailableEpisodes: [TrackedEpisodeMetadata],
                              now: Date) -> SeriesAvailability {
        if isCancelled(record.snapshot.tmdbStatus) {
            return .cancelled
        }

        if isHiatus(record.snapshot.tmdbStatus) {
            return .hiatus
        }

        if !unwatchedAvailableEpisodes.isEmpty {
            return .available
        }

        if let nextAirDate = upcomingDate(for: record, now: now) {
            if availableEpisodes.isEmpty {
                return .unreleased(nextAirDate)
            }

            return .waitingForNextEpisode(nextAirDate)
        }

        if isEnded(record.snapshot.tmdbStatus) {
            return record.watchedEpisodeIDs.count >= record.episodes.count ? .completed : .available
        }

        if record.snapshot.firstAirDate == nil && availableEpisodes.isEmpty {
            return .unreleasedUnknownDate
        }

        return record.episodes.isEmpty ? .unknown : .waitingForNextSeason
    }

    private func upcomingDate(for record: TrackedSeriesRecord, now: Date) -> Date? {
        upcomingEpisode(for: record, now: now)?.airDate
    }

    private func upcomingEpisode(for record: TrackedSeriesRecord, now: Date) -> TrackedEpisodeMetadata? {
        if let nextEpisode = record.snapshot.nextEpisode,
           let nextAirDate = nextEpisode.airDate,
           calendar.startOfDay(for: nextAirDate) > calendar.startOfDay(for: now) {
            return nextEpisode
        }

        return sortedEpisodes(record.episodes)
            .first { episode in
                guard let airDate = episode.airDate else {
                    return false
                }

                return calendar.startOfDay(for: airDate) > calendar.startOfDay(for: now)
            }
    }

    private func isAvailable(_ episode: TrackedEpisodeMetadata, now: Date) -> Bool {
        guard let airDate = episode.airDate else {
            return false
        }

        return calendar.startOfDay(for: airDate) <= calendar.startOfDay(for: now)
    }

    private func sortedEpisodes(_ episodes: [TrackedEpisodeMetadata]) -> [TrackedEpisodeMetadata] {
        episodes.sorted {
            if $0.seasonNumber == $1.seasonNumber {
                return $0.episodeNumber < $1.episodeNumber
            }

            return $0.seasonNumber < $1.seasonNumber
        }
    }

    private func isCancelled(_ status: String?) -> Bool {
        status?.localizedCaseInsensitiveCompare("Canceled") == .orderedSame
            || status?.localizedCaseInsensitiveCompare("Cancelled") == .orderedSame
    }

    private func isHiatus(_ status: String?) -> Bool {
        status?.localizedCaseInsensitiveCompare("Hiatus") == .orderedSame
    }

    private func isEnded(_ status: String?) -> Bool {
        status?.localizedCaseInsensitiveCompare("Ended") == .orderedSame
    }
}
