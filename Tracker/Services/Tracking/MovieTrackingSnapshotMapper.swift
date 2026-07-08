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

        let mediaID = TrackedMediaID.movie(response.id)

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
            genres: genres(from: response, mediaID: mediaID),
            countries: countries(from: response, mediaID: mediaID),
            productionCompanies: productionCompanies(from: response, mediaID: mediaID),
            lastRefreshedAt: now,
            nextRefreshAt: now.addingTimeInterval(refreshInterval)
        )
    }

    private func genres(from response: TMDBMovieDetailsResponse,
                        mediaID: TrackedMediaID) -> [TrackedGenreMetadata] {
        response.genres?.map {
            TrackedGenreMetadata(mediaID: mediaID, genreID: $0.id, name: $0.name)
        } ?? []
    }

    private func countries(from response: TMDBMovieDetailsResponse,
                           mediaID: TrackedMediaID) -> [TrackedCountryMetadata] {
        if let countries = response.productionCountries?.compactMap({ country -> TrackedCountryMetadata? in
            guard let code = country.iso31661, !code.isEmpty else {
                return nil
            }

            let name = country.name.nonEmptyValue ?? code
            return TrackedCountryMetadata(mediaID: mediaID, countryCode: code, name: name)
        }), !countries.isEmpty {
            return countries
        }

        return response.originCountry?.map {
            TrackedCountryMetadata(mediaID: mediaID, countryCode: $0, name: $0)
        } ?? []
    }

    private func productionCompanies(from response: TMDBMovieDetailsResponse,
                                     mediaID: TrackedMediaID) -> [TrackedProductionCompanyMetadata] {
        response.productionCompanies?.map {
            TrackedProductionCompanyMetadata(
                mediaID: mediaID,
                productionCompanyID: $0.id,
                name: $0.name,
                logoPath: $0.logoPath,
                originCountry: $0.originCountry
            )
        } ?? []
    }
}
