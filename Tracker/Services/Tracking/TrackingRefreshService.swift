//
//  TrackingRefreshService.swift
//  Tracker
//
//  Created by Philip Zakharov on 31.05.2026.
//

import Foundation

@MainActor
struct TrackingRefreshService {
    let repository: any TrackingRepositoryProtocol
    let networking: NetworkingManager
    let movieMapper: MovieTrackingSnapshotMapper
    let seriesMapper: SeriesTrackingSnapshotMapper

    init(repository: any TrackingRepositoryProtocol,
         networking: NetworkingManager,
         movieMapper: MovieTrackingSnapshotMapper = MovieTrackingSnapshotMapper(),
         seriesMapper: SeriesTrackingSnapshotMapper = SeriesTrackingSnapshotMapper()) {
        self.repository = repository
        self.networking = networking
        self.movieMapper = movieMapper
        self.seriesMapper = seriesMapper
    }

    func refreshIfNeeded(now: Date = Date()) async {
        await refreshMoviesIfNeeded(now: now)
        await refreshSeriesIfNeeded(now: now)
    }

    func refreshMoviesIfNeeded(now: Date = Date()) async {
        let candidates = repository.movieRefreshCandidates(now: now)

        for candidate in candidates {
            await refresh(candidate, now: now)
        }
    }

    func refreshSeriesIfNeeded(now: Date = Date()) async {
        let candidates = repository.seriesRefreshCandidates(now: now)

        for candidate in candidates {
            await refresh(candidate, now: now)
        }
    }

    private func refresh(_ record: TrackedMovieRecord, now: Date) async {
        do {
            let response = try await networking.fetchMovieDetails(id: record.id.tmdbID)
            let digitalReleaseDate = await fetchDigitalReleaseDate(movieID: record.id.tmdbID)
            repository.updateMovieSnapshotIfFollowing(
                movieMapper.map(
                    response,
                    digitalReleaseDate: digitalReleaseDate,
                    now: now
                ),
                now: now
            )
        } catch {
            debugPrint("Failed to refresh tracked movie \(record.id.tmdbID): \(error)")
        }
    }

    private func fetchDigitalReleaseDate(movieID: Int) async -> Date? {
        do {
            let response = try await networking.fetchMovieReleaseDates(id: movieID)
            return MovieDigitalReleaseDateResolver().digitalReleaseDate(from: response)
        } catch {
            debugPrint("Failed to refresh movie release dates \(movieID): \(error)")
            return nil
        }
    }

    private func refresh(_ record: TrackedSeriesRecord, now: Date) async {
        do {
            let details = try await networking.fetchSeriesDetails(id: record.id.tmdbID)
            let seasonDetails = try await fetchSeasonDetails(for: details, seriesID: record.id.tmdbID)
            let payload = seriesMapper.map(details: details, seasonDetails: seasonDetails, now: now)

            repository.updateSeriesSnapshotIfFollowing(
                snapshot: payload.snapshot,
                seasons: payload.seasons,
                episodes: payload.episodes,
                now: now
            )
        } catch {
            debugPrint("Failed to refresh tracked series \(record.id.tmdbID): \(error)")
        }
    }

    private func fetchSeasonDetails(
        for details: TMDBSeriesDetailsResponse,
        seriesID: Int
    ) async throws -> [TMDBSeriesSeasonsDetailsResponse] {
        let seasonNumbers = details.seasons?
            .compactMap(\.seasonNumber)
            .filter { $0 > 0 } ?? []
        var responses: [TMDBSeriesSeasonsDetailsResponse] = []

        for seasonNumber in seasonNumbers {
            let response = try await networking.fetchSeriesSeasonDetails(
                seriesId: seriesID,
                seasonNumber: seasonNumber
            )
            responses.append(response)
        }

        return responses
    }
}
