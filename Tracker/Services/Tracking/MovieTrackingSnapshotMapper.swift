//
//  MovieTrackingSnapshotMapper.swift
//  Tracker
//
//  Created by Philip Zakharov on 31.05.2026.
//

import Foundation

struct MovieTrackingSnapshotMapper {
    private let dateParser: TMDBDateParser
    private let availabilityPolicy: MovieAvailabilityPolicy
    private let refreshInterval: TimeInterval

    init(dateParser: TMDBDateParser = TMDBDateParser(),
         availabilityPolicy: MovieAvailabilityPolicy = MovieAvailabilityPolicy(),
         refreshInterval: TimeInterval = 60 * 60 * 24) {
        self.dateParser = dateParser
        self.availabilityPolicy = availabilityPolicy
        self.refreshInterval = refreshInterval
    }

    func map(
        _ response: TMDBMovieDetailsResponse,
        digitalReleaseDate: Date? = nil,
        now: Date = Date()
    ) -> TrackedMovieSnapshot {
        let releaseDate = dateParser.date(from: response.releaseDate)
        let availability = availabilityPolicy.availability(
            status: response.status,
            releaseDate: releaseDate,
            digitalReleaseDate: digitalReleaseDate,
            preference: MovieAvailabilityPreference.current,
            now: now
        )

        return TrackedMovieSnapshot(
            tmdbID: response.id,
            title: response.title ?? response.originalTitle ?? "Untitled",
            posterPath: response.posterPath,
            backdropPath: response.backdropPath,
            releaseDate: releaseDate,
            digitalReleaseDate: digitalReleaseDate,
            runtime: response.runtime,
            tmdbStatus: response.status.nonEmptyValue,
            availability: availability,
            lastRefreshedAt: now,
            nextRefreshAt: now.addingTimeInterval(refreshInterval)
        )
    }
}
