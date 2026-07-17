//
//  TrackingTypes.swift
//  Tracker
//
//  Created by Philip Zakharov on 31.05.2026.
//

import Foundation

enum TrackedMediaKind: String, Hashable, Sendable {
    case movie
    case series
}

struct TrackedMediaID: Hashable, Identifiable, Sendable {
    let kind: TrackedMediaKind
    let tmdbID: Int

    var id: String {
        "\(kind.rawValue)-\(tmdbID)"
    }

    static func movie(_ tmdbID: Int) -> Self {
        TrackedMediaID(kind: .movie, tmdbID: tmdbID)
    }

    static func series(_ tmdbID: Int) -> Self {
        TrackedMediaID(kind: .series, tmdbID: tmdbID)
    }
}

enum WatchState: String, Hashable, Sendable {
    case notWatched
    case watched
    case paused
    case dropped
    case deferred
    case rewatchWanted
}

enum ReleaseAvailability: Hashable, Sendable {
    case unreleasedUnknownDate
    case unreleased(Date)
    case available
    case cancelled
    case unknown

    var isVisibleInAvailable: Bool {
        self == .available
    }

    var releaseDate: Date? {
        guard case .unreleased(let date) = self else {
            return nil
        }

        return date
    }
}

struct TrackedMovieSnapshot: Hashable, Identifiable, Sendable {
    let id: TrackedMediaID
    var title: String
    var posterPath: String?
    var backdropPath: String?
    var releaseDate: Date?
    var digitalReleaseDate: Date?
    var runtime: Int?
    var tmdbStatus: String?
    var availability: ReleaseAvailability
    var genres: [TrackedGenreMetadata]
    var countries: [TrackedCountryMetadata]
    var productionCompanies: [TrackedProductionCompanyMetadata]
    var lastRefreshedAt: Date
    var nextRefreshAt: Date

    init(tmdbID: Int,
         title: String,
         posterPath: String?,
         backdropPath: String?,
         releaseDate: Date?,
         digitalReleaseDate: Date? = nil,
         runtime: Int?,
         tmdbStatus: String?,
         availability: ReleaseAvailability,
         genres: [TrackedGenreMetadata] = [],
         countries: [TrackedCountryMetadata] = [],
         productionCompanies: [TrackedProductionCompanyMetadata] = [],
         lastRefreshedAt: Date,
         nextRefreshAt: Date) {
        id = .movie(tmdbID)
        self.title = title
        self.posterPath = posterPath
        self.backdropPath = backdropPath
        self.releaseDate = releaseDate
        self.digitalReleaseDate = digitalReleaseDate
        self.runtime = runtime
        self.tmdbStatus = tmdbStatus
        self.availability = availability
        self.genres = genres
        self.countries = countries
        self.productionCompanies = productionCompanies
        self.lastRefreshedAt = lastRefreshedAt
        self.nextRefreshAt = nextRefreshAt
    }
}

struct TrackedMovieRecord: Hashable, Identifiable, Sendable {
    var snapshot: TrackedMovieSnapshot
    var isFollowing: Bool
    var watchState: WatchState
    var createdAt: Date
    var updatedAt: Date

    var id: TrackedMediaID {
        snapshot.id
    }

    var isWatched: Bool {
        watchState == .watched
    }
}

enum SeriesUserState: String, Hashable, Sendable {
    case following
    case watching
    case paused
    case dropped
}

enum SeriesAvailability: Hashable, Sendable {
    case unreleasedUnknownDate
    case unreleased(Date)
    case available
    case waitingForNextEpisode(Date)
    case waitingForNextSeason
    case completed
    case cancelled
    case hiatus
    case unknown

    var upcomingDate: Date? {
        switch self {
        case .unreleased(let date), .waitingForNextEpisode(let date):
            return date
        case .unreleasedUnknownDate,
             .available,
             .waitingForNextSeason,
             .completed,
             .cancelled,
             .hiatus,
             .unknown:
            return nil
        }
    }
}

struct TrackedSeriesSnapshot: Hashable, Identifiable, Sendable {
    let id: TrackedMediaID
    var title: String
    var posterPath: String?
    var backdropPath: String?
    var firstAirDate: Date?
    var lastAirDate: Date?
    var tmdbStatus: String?
    var isInProduction: Bool?
    var numberOfEpisodes: Int?
    var numberOfSeasons: Int?
    var genres: [TrackedGenreMetadata]
    var countries: [TrackedCountryMetadata]
    var productionCompanies: [TrackedProductionCompanyMetadata]
    var nextEpisode: TrackedEpisodeMetadata?
    var lastEpisode: TrackedEpisodeMetadata?
    var lastRefreshedAt: Date
    var nextRefreshAt: Date

    init(tmdbID: Int,
         title: String,
         posterPath: String?,
         backdropPath: String?,
         firstAirDate: Date?,
         lastAirDate: Date?,
         tmdbStatus: String?,
         isInProduction: Bool?,
         numberOfEpisodes: Int?,
         numberOfSeasons: Int?,
         genres: [TrackedGenreMetadata] = [],
         countries: [TrackedCountryMetadata] = [],
         productionCompanies: [TrackedProductionCompanyMetadata] = [],
         nextEpisode: TrackedEpisodeMetadata?,
         lastEpisode: TrackedEpisodeMetadata?,
         lastRefreshedAt: Date,
         nextRefreshAt: Date) {
        id = .series(tmdbID)
        self.title = title
        self.posterPath = posterPath
        self.backdropPath = backdropPath
        self.firstAirDate = firstAirDate
        self.lastAirDate = lastAirDate
        self.tmdbStatus = tmdbStatus
        self.isInProduction = isInProduction
        self.numberOfEpisodes = numberOfEpisodes
        self.numberOfSeasons = numberOfSeasons
        self.genres = genres
        self.countries = countries
        self.productionCompanies = productionCompanies
        self.nextEpisode = nextEpisode
        self.lastEpisode = lastEpisode
        self.lastRefreshedAt = lastRefreshedAt
        self.nextRefreshAt = nextRefreshAt
    }
}

struct TrackedGenreMetadata: Hashable, Identifiable, Sendable {
    let id: String
    let mediaID: TrackedMediaID
    let genreID: Int
    let name: String

    init(mediaID: TrackedMediaID, genreID: Int, name: String) {
        self.mediaID = mediaID
        self.genreID = genreID
        self.name = name
        id = "\(mediaID.id)-genre-\(genreID)"
    }
}

struct TrackedCountryMetadata: Hashable, Identifiable, Sendable {
    let id: String
    let mediaID: TrackedMediaID
    let countryCode: String
    let name: String

    init(mediaID: TrackedMediaID, countryCode: String, name: String) {
        self.mediaID = mediaID
        self.countryCode = countryCode
        self.name = name
        id = "\(mediaID.id)-country-\(countryCode)"
    }
}

struct TrackedProductionCompanyMetadata: Hashable, Identifiable, Sendable {
    let id: String
    let mediaID: TrackedMediaID
    let productionCompanyID: Int
    let name: String
    var logoPath: String?
    var originCountry: String?

    init(mediaID: TrackedMediaID, productionCompanyID: Int, name: String, logoPath: String?, originCountry: String?) {
        self.mediaID = mediaID
        self.productionCompanyID = productionCompanyID
        self.name = name
        self.logoPath = logoPath
        self.originCountry = originCountry
        id = "\(mediaID.id)-production-company-\(productionCompanyID)"
    }
}

struct TrackedSeasonMetadata: Hashable, Identifiable, Sendable {
    let id: Int
    let seriesID: TrackedMediaID
    let seasonNumber: Int
    var title: String
    var airDate: Date?
    var episodeCount: Int?
}

struct TrackedEpisodeMetadata: Hashable, Identifiable, Sendable {
    let id: Int
    let seriesID: TrackedMediaID
    let seasonNumber: Int
    let episodeNumber: Int
    var title: String
    var airDate: Date?
    var stillPath: String?
    var runtime: Int?

    var episodeCode: String {
        "S\(seasonNumber) E\(episodeNumber)"
    }
}

extension TrackedEpisodeMetadata {
    func hasAired(by date: Date, calendar: Calendar = .current) -> Bool {
        guard let airDate else {
            return false
        }

        return calendar.startOfDay(for: airDate) <= calendar.startOfDay(for: date)
    }
}

struct TrackedSeriesRecord: Hashable, Identifiable, Sendable {
    var snapshot: TrackedSeriesSnapshot
    var userState: SeriesUserState
    var seasons: [TrackedSeasonMetadata]
    var episodes: [TrackedEpisodeMetadata]
    var watchedEpisodeIDs: Set<Int>
    var lastEpisodeMarkedAt: Date?
    var createdAt: Date
    var updatedAt: Date

    var id: TrackedMediaID {
        snapshot.id
    }

    var isFollowing: Bool {
        true
    }

    var isVisibleOnHome: Bool {
        userState != .paused && userState != .dropped
    }

    var isFullyWatched: Bool {
        !episodes.isEmpty && watchedEpisodeIDs.count >= episodes.count
    }
}

struct SeriesHomeItem: Hashable, Identifiable, Sendable {
    let id: TrackedMediaID
    var title: String
    var posterPath: String?
    var backdropPath: String?
    var firstAirDate: Date?
    var genres: [TrackedGenreMetadata]
    var createdAt: Date
    var lastEpisodeMarkedAt: Date?
    var availability: SeriesAvailability
    var nextAvailableEpisode: TrackedEpisodeMetadata?
    var currentSeasonNumber: Int?
    var remainingEpisodesInCurrentSeason: Int
    var remainingSeasonsCount: Int
    var availableEpisodesCount: Int
    var airedEpisodesCount: Int
    var watchedEpisodesCount: Int
    var nextUpcomingEpisode: TrackedEpisodeMetadata?
    var nextAirDate: Date?

    var isAvailable: Bool {
        nextAvailableEpisode != nil
    }
}

struct TrackingStatsSnapshot: Hashable, Sendable {
    var followingMovies: Int = 0
    var watchedMovies: Int = 0
    var followingSeries: Int = 0
    var watchedSeries: Int = 0
    var pausedSeries: Int = 0
    var droppedSeries: Int = 0
}

struct ProfileTrackingSnapshot: Hashable, Sendable {
    let movies: [TrackedMovieRecord]
    let series: [TrackedSeriesRecord]

    var trackedMediaCount: Int {
        movies.count + series.count
    }
}

struct HomeTrackingSnapshot: Hashable, Sendable {
    var upcomingMovies: [TrackedMovieRecord] = []
    var upcomingSeries: [SeriesHomeItem] = []
    var availableMovies: [TrackedMovieRecord] = []
    var availableSeries: [SeriesHomeItem] = []

    var isEmpty: Bool {
        upcomingMovies.isEmpty
            && upcomingSeries.isEmpty
            && availableMovies.isEmpty
            && availableSeries.isEmpty
    }
}
