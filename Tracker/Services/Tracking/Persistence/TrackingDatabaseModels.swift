//
//  TrackingDatabaseModels.swift
//  Tracker
//
//  Created by Philip Zakharov on 01.06.2026.
//

import Foundation
import SQLiteData

@Table("trackedMedia")
nonisolated struct TrackedMediaRecordRow: Hashable, Identifiable {
    @Column(primaryKey: true)
    var id: String
    var kind: String
    var tmdbID: Int
    var title: String
    var posterPath: String?
    var backdropPath: String?
    var releaseDate: Date?
    var digitalReleaseDate: Date?
    var runtime: Int?
    var firstAirDate: Date?
    var lastAirDate: Date?
    var tmdbStatus: String?
    var availability: String?
    var isFollowing: Bool
    var watchState: String?
    var userState: String?
    var isInProduction: Bool?
    var numberOfEpisodes: Int?
    var numberOfSeasons: Int?
    var nextEpisodeID: Int?
    var lastEpisodeID: Int?
    var lastEpisodeMarkedAt: Date?
    var createdAt: Date
    var updatedAt: Date
    var lastRefreshedAt: Date
    var nextRefreshAt: Date
}

@Table("trackedGenres")
nonisolated struct TrackedGenreRecordRow: Hashable, Identifiable {
    @Column(primaryKey: true)
    var id: String
    var mediaID: String
    var genreID: Int
    var name: String
}

@Table("trackedCountries")
nonisolated struct TrackedCountryRecordRow: Hashable, Identifiable {
    @Column(primaryKey: true)
    var id: String
    var mediaID: String
    var countryCode: String
    var name: String
}

@Table("trackedProductionCompanies")
nonisolated struct TrackedProductionCompanyRecordRow: Hashable, Identifiable {
    @Column(primaryKey: true)
    var id: String
    var mediaID: String
    var productionCompanyID: Int
    var name: String
    var logoPath: String?
    var originCountry: String?
}

@Table("trackedSeasons")
nonisolated struct TrackedSeasonRecordRow: Hashable, Identifiable {
    @Column(primaryKey: true)
    var id: String
    var tmdbID: Int
    var seriesID: String
    var seasonNumber: Int
    var title: String
    var airDate: Date?
    var episodeCount: Int?
}

@Table("trackedEpisodes")
nonisolated struct TrackedEpisodeRecordRow: Hashable, Identifiable {
    @Column(primaryKey: true)
    var id: String
    var tmdbID: Int
    var seriesID: String
    var seasonNumber: Int
    var episodeNumber: Int
    var title: String
    var airDate: Date?
    var stillPath: String?
    var runtime: Int?
}

@Table("watchedEpisodes")
nonisolated struct WatchedEpisodeRecordRow: Hashable, Identifiable {
    @Column(primaryKey: true)
    var id: String
    var episodeID: Int
    var seriesID: String
    var watchedAt: Date
}

@Table("trackingStats")
nonisolated struct TrackingStatsRecordRow: Hashable, Identifiable {
    @Column(primaryKey: true)
    var id: String
    var followingMovies: Int
    var watchedMovies: Int
    var followingSeries: Int
    var watchedSeries: Int
    var pausedSeries: Int
    var droppedSeries: Int
}
