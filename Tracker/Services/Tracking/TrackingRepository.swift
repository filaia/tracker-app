//
//  TrackingRepository.swift
//  Tracker
//
//  Created by Philip Zakharov on 31.05.2026.
//

import Foundation
import Observation

@MainActor
protocol TrackingRepositoryProtocol: AnyObject {
    func movieRecord(for id: TrackedMediaID) -> TrackedMovieRecord?
    func seriesRecord(for id: TrackedMediaID) -> TrackedSeriesRecord?
    func followMovie(snapshot: TrackedMovieSnapshot, now: Date)
    func followSeries(snapshot: TrackedSeriesSnapshot,
                      seasons: [TrackedSeasonMetadata],
                      episodes: [TrackedEpisodeMetadata],
                      now: Date)
    func markSeriesWatching(_ id: TrackedMediaID, now: Date)
    func pauseSeries(_ id: TrackedMediaID, now: Date)
    func dropSeries(_ id: TrackedMediaID, now: Date)
    func unfollow(_ id: TrackedMediaID)
    func deleteAllData()
    func markWatched(_ id: TrackedMediaID, now: Date)
    func markUnwatched(_ id: TrackedMediaID, now: Date)
    func setEpisodeWatched(_ episodeID: Int, in seriesID: TrackedMediaID, now: Date)
    func setEpisodesWatched(_ episodeIDs: Set<Int>, in seriesID: TrackedMediaID, now: Date)
    func markAllEpisodesWatched(in seriesID: TrackedMediaID, now: Date)
    func setEpisodeUnwatched(_ episodeID: Int, in seriesID: TrackedMediaID, now: Date)
    func setEpisodesUnwatched(_ episodeIDs: Set<Int>, in seriesID: TrackedMediaID, now: Date)
    func clearWatchedEpisodes(in seriesID: TrackedMediaID, now: Date)
    func updateMovieSnapshotIfFollowing(_ snapshot: TrackedMovieSnapshot, now: Date)
    func updateSeriesSnapshotIfFollowing(snapshot: TrackedSeriesSnapshot,
                                         seasons: [TrackedSeasonMetadata],
                                         episodes: [TrackedEpisodeMetadata],
                                         now: Date)
    func homeSnapshot(now: Date) -> HomeTrackingSnapshot
    func statsSnapshot() -> TrackingStatsSnapshot
    func profileSnapshot() -> ProfileTrackingSnapshot
    func movieRefreshCandidates(now: Date) -> [TrackedMovieRecord]
    func seriesRefreshCandidates(now: Date) -> [TrackedSeriesRecord]
}

@Observable
@MainActor
final class TrackingRepository: TrackingRepositoryProtocol {
    private var movieRecords: [TrackedMediaID: TrackedMovieRecord] = [:]
    private var seriesRecords: [TrackedMediaID: TrackedSeriesRecord] = [:]
    private let selector: HomeTrackingSelector

    init(selector: HomeTrackingSelector = HomeTrackingSelector()) {
        self.selector = selector
    }

    func movieRecord(for id: TrackedMediaID) -> TrackedMovieRecord? {
        movieRecords[id]
    }

    func seriesRecord(for id: TrackedMediaID) -> TrackedSeriesRecord? {
        seriesRecords[id]
    }

    func followMovie(snapshot: TrackedMovieSnapshot, now: Date = Date()) {
        if var record = movieRecords[snapshot.id] {
            record.snapshot = snapshot
            record.isFollowing = true
            record.watchState = .notWatched
            record.updatedAt = now
            movieRecords[snapshot.id] = record
            return
        }

        movieRecords[snapshot.id] = TrackedMovieRecord(
            snapshot: snapshot,
            isFollowing: true,
            watchState: .notWatched,
            createdAt: now,
            updatedAt: now
        )
    }

    func followSeries(snapshot: TrackedSeriesSnapshot,
                      seasons: [TrackedSeasonMetadata],
                      episodes: [TrackedEpisodeMetadata],
                      now: Date = Date()) {
        if var record = seriesRecords[snapshot.id] {
            record.snapshot = snapshot
            record.seasons = seasons
            record.episodes = episodes
            record.userState = record.userState == .dropped ? .following : record.userState
            record.updatedAt = now
            seriesRecords[snapshot.id] = record
            return
        }

        seriesRecords[snapshot.id] = TrackedSeriesRecord(
            snapshot: snapshot,
            userState: .following,
            seasons: seasons,
            episodes: episodes,
            watchedEpisodeIDs: [],
            lastEpisodeMarkedAt: nil,
            createdAt: now,
            updatedAt: now
        )
    }

    func markSeriesWatching(_ id: TrackedMediaID, now: Date = Date()) {
        guard var record = seriesRecords[id] else {
            return
        }

        record.userState = .watching
        record.updatedAt = now
        seriesRecords[id] = record
    }

    func pauseSeries(_ id: TrackedMediaID, now: Date = Date()) {
        guard var record = seriesRecords[id] else {
            return
        }

        record.userState = .paused
        record.updatedAt = now
        seriesRecords[id] = record
    }

    func dropSeries(_ id: TrackedMediaID, now: Date = Date()) {
        guard var record = seriesRecords[id] else {
            return
        }

        record.userState = .dropped
        record.updatedAt = now
        seriesRecords[id] = record
    }

    func unfollow(_ id: TrackedMediaID) {
        movieRecords[id] = nil
        seriesRecords[id] = nil
    }

    func deleteAllData() {
        movieRecords.removeAll()
        seriesRecords.removeAll()
    }

    func markWatched(_ id: TrackedMediaID, now: Date = Date()) {
        guard var record = movieRecords[id] else {
            return
        }

        record.isFollowing = true
        record.watchState = .watched
        record.updatedAt = now
        movieRecords[id] = record
    }

    func markUnwatched(_ id: TrackedMediaID, now: Date = Date()) {
        guard var record = movieRecords[id] else {
            return
        }

        record.watchState = .notWatched
        record.updatedAt = now
        movieRecords[id] = record
    }

    func setEpisodeWatched(_ episodeID: Int, in seriesID: TrackedMediaID, now: Date = Date()) {
        setEpisodesWatched([episodeID], in: seriesID, now: now)
    }

    func setEpisodesWatched(_ episodeIDs: Set<Int>, in seriesID: TrackedMediaID, now: Date = Date()) {
        guard var record = seriesRecords[seriesID] else {
            return
        }

        let availableEpisodeIDs = Set(
            record.episodes
                .filter { episodeIDs.contains($0.id) && $0.hasAired(by: now) }
                .map(\.id)
        )
        let newEpisodeIDs = availableEpisodeIDs.subtracting(record.watchedEpisodeIDs)
        record.userState = .watching
        record.watchedEpisodeIDs.formUnion(newEpisodeIDs)
        if !newEpisodeIDs.isEmpty {
            record.lastEpisodeMarkedAt = now
        }
        record.updatedAt = now
        seriesRecords[seriesID] = record
    }

    func markAllEpisodesWatched(in seriesID: TrackedMediaID, now: Date = Date()) {
        guard let record = seriesRecords[seriesID] else {
            return
        }

        setEpisodesWatched(Set(record.episodes.map(\.id)), in: seriesID, now: now)
    }

    func setEpisodeUnwatched(_ episodeID: Int, in seriesID: TrackedMediaID, now: Date = Date()) {
        setEpisodesUnwatched([episodeID], in: seriesID, now: now)
    }

    func setEpisodesUnwatched(_ episodeIDs: Set<Int>, in seriesID: TrackedMediaID, now: Date = Date()) {
        guard var record = seriesRecords[seriesID] else {
            return
        }

        record.watchedEpisodeIDs.subtract(episodeIDs)
        record.updatedAt = now
        seriesRecords[seriesID] = record
    }

    func clearWatchedEpisodes(in seriesID: TrackedMediaID, now: Date = Date()) {
        guard var record = seriesRecords[seriesID] else {
            return
        }

        record.userState = .following
        record.watchedEpisodeIDs.removeAll()
        record.updatedAt = now
        seriesRecords[seriesID] = record
    }

    func updateMovieSnapshotIfFollowing(_ snapshot: TrackedMovieSnapshot, now: Date = Date()) {
        guard var record = movieRecords[snapshot.id], record.isFollowing else {
            return
        }

        record.snapshot = snapshot
        record.updatedAt = now
        movieRecords[snapshot.id] = record
    }

    func updateSeriesSnapshotIfFollowing(snapshot: TrackedSeriesSnapshot,
                                         seasons: [TrackedSeasonMetadata],
                                         episodes: [TrackedEpisodeMetadata],
                                         now: Date = Date()) {
        guard var record = seriesRecords[snapshot.id], record.isFollowing else {
            return
        }

        record.snapshot = snapshot
        record.seasons = seasons
        record.episodes = episodes
        record.updatedAt = now
        seriesRecords[snapshot.id] = record
    }

    func homeSnapshot(now: Date = Date()) -> HomeTrackingSnapshot {
        selector.snapshot(
            movieRecords: Array(movieRecords.values),
            seriesRecords: Array(seriesRecords.values),
            now: now
        )
    }

    func statsSnapshot() -> TrackingStatsSnapshot {
        var stats = movieRecords.values.reduce(into: TrackingStatsSnapshot()) { stats, record in
            guard record.isFollowing else {
                return
            }

            stats.followingMovies += 1

            if record.isWatched {
                stats.watchedMovies += 1
            }
        }

        for record in seriesRecords.values {
            stats.followingSeries += 1

            if record.userState == .dropped {
                stats.droppedSeries += 1
            }

            if record.userState == .paused {
                stats.pausedSeries += 1
            }

            if record.isFullyWatched {
                stats.watchedSeries += 1
            }
        }

        return stats
    }

    func profileSnapshot() -> ProfileTrackingSnapshot {
        ProfileTrackingSnapshot(
            movies: Array(movieRecords.values),
            series: Array(seriesRecords.values)
        )
    }

    func movieRefreshCandidates(now: Date = Date()) -> [TrackedMovieRecord] {
        movieRecords.values
            .filter { record in
                record.isFollowing
                    && !record.isWatched
                    && record.snapshot.nextRefreshAt <= now
            }
            .sorted { $0.snapshot.nextRefreshAt < $1.snapshot.nextRefreshAt }
    }

    func seriesRefreshCandidates(now: Date = Date()) -> [TrackedSeriesRecord] {
        seriesRecords.values
            .filter { record in
                record.isFollowing
                    && record.snapshot.nextRefreshAt <= now
            }
            .sorted { $0.snapshot.nextRefreshAt < $1.snapshot.nextRefreshAt }
    }
}
