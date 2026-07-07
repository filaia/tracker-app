//
//  TrackingDatabase.swift
//  Tracker
//
//  Created by Philip Zakharov on 01.06.2026.
//

import Foundation
import SQLiteData

struct TrackingDatabaseStore {
    let database: any DatabaseWriter
    let syncEngine: SyncEngine
}

enum TrackingDatabase {
    static func liveStore(startImmediately: Bool = true) throws -> TrackingDatabaseStore {
        var configuration = baseConfiguration
        configuration.prepareDatabase { db in
            #if DEBUG
            db.trace {
                print($0.expandedDescription)
            }
            #endif
        }

        let database = try SQLiteData.defaultDatabase(configuration: configuration)
        try migrate(database)
        let syncEngine = try SyncEngine(
            for: database,
            tables:
                TrackedMediaRecordRow.self,
                TrackedGenreRecordRow.self,
                TrackedCountryRecordRow.self,
                TrackedProductionCompanyRecordRow.self,
                TrackedSeasonRecordRow.self,
                TrackedEpisodeRecordRow.self,
                WatchedEpisodeRecordRow.self,
                TrackingStatsRecordRow.self,
            containerIdentifier: TrackingCloudConfiguration.containerIdentifier,
            defaultZone: TrackingCloudConfiguration.zone,
            startImmediately: startImmediately)

        return TrackingDatabaseStore(database: database, syncEngine: syncEngine)
    }

    static func liveDatabase() throws -> any DatabaseWriter {
        try liveStore().database
    }

    static func previewDatabase() -> any DatabaseWriter {
        do {
            let database = try DatabaseQueue(configuration: baseConfiguration)
            try migrate(database)
            return database
        } catch {
            fatalError("Unable to create preview tracking database: \(error)")
        }
    }

    private static var baseConfiguration: Configuration {
        Configuration()
    }

    private static func migrate(_ database: any DatabaseWriter) throws {
        var migrator = DatabaseMigrator()

        #if DEBUG
        migrator.eraseDatabaseOnSchemaChange = true
        #endif

        migrator.registerMigration("Create tracking tables") { db in
            try #sql(
                """
                CREATE TABLE "trackedMedia" (
                  "id" TEXT PRIMARY KEY NOT NULL,
                  "kind" TEXT NOT NULL,
                  "tmdbID" INTEGER NOT NULL,
                  "title" TEXT NOT NULL,
                  "posterPath" TEXT,
                  "backdropPath" TEXT,
                  "releaseDate" TEXT,
                  "runtime" INTEGER,
                  "firstAirDate" TEXT,
                  "lastAirDate" TEXT,
                  "tmdbStatus" TEXT,
                  "availability" TEXT,
                  "isFollowing" INTEGER NOT NULL,
                  "watchState" TEXT,
                  "userState" TEXT,
                  "isInProduction" INTEGER,
                  "numberOfEpisodes" INTEGER,
                  "numberOfSeasons" INTEGER,
                  "nextEpisodeID" INTEGER,
                  "lastEpisodeID" INTEGER,
                  "lastEpisodeMarkedAt" TEXT,
                  "createdAt" TEXT NOT NULL,
                  "updatedAt" TEXT NOT NULL,
                  "lastRefreshedAt" TEXT NOT NULL,
                  "nextRefreshAt" TEXT NOT NULL
                ) STRICT
                """
            )
            .execute(db)

            try #sql(
                """
                CREATE TABLE "trackedGenres" (
                  "id" TEXT PRIMARY KEY NOT NULL,
                  "mediaID" TEXT NOT NULL,
                  "genreID" INTEGER NOT NULL,
                  "name" TEXT NOT NULL
                ) STRICT
                """
            )
            .execute(db)

            try #sql(
                """
                CREATE TABLE "trackedCountries" (
                  "id" TEXT PRIMARY KEY NOT NULL,
                  "mediaID" TEXT NOT NULL,
                  "countryCode" TEXT NOT NULL,
                  "name" TEXT NOT NULL
                ) STRICT
                """
            )
            .execute(db)

            try #sql(
                """
                CREATE TABLE "trackedProductionCompanies" (
                  "id" TEXT PRIMARY KEY NOT NULL,
                  "mediaID" TEXT NOT NULL,
                  "productionCompanyID" INTEGER NOT NULL,
                  "name" TEXT NOT NULL,
                  "logoPath" TEXT,
                  "originCountry" TEXT
                ) STRICT
                """
            )
            .execute(db)

            try #sql(
                """
                CREATE TABLE "trackedSeasons" (
                  "id" TEXT PRIMARY KEY NOT NULL,
                  "tmdbID" INTEGER NOT NULL,
                  "seriesID" TEXT NOT NULL,
                  "seasonNumber" INTEGER NOT NULL,
                  "title" TEXT NOT NULL,
                  "airDate" TEXT,
                  "episodeCount" INTEGER
                ) STRICT
                """
            )
            .execute(db)

            try #sql(
                """
                CREATE TABLE "trackedEpisodes" (
                  "id" TEXT PRIMARY KEY NOT NULL,
                  "tmdbID" INTEGER NOT NULL,
                  "seriesID" TEXT NOT NULL,
                  "seasonNumber" INTEGER NOT NULL,
                  "episodeNumber" INTEGER NOT NULL,
                  "title" TEXT NOT NULL,
                  "airDate" TEXT,
                  "stillPath" TEXT,
                  "runtime" INTEGER
                ) STRICT
                """
            )
            .execute(db)

            try #sql(
                """
                CREATE TABLE "watchedEpisodes" (
                  "id" TEXT PRIMARY KEY NOT NULL,
                  "episodeID" INTEGER NOT NULL,
                  "seriesID" TEXT NOT NULL,
                  "watchedAt" TEXT NOT NULL
                ) STRICT
                """
            )
            .execute(db)

            try #sql(
                """
                CREATE TABLE "trackingStats" (
                  "id" TEXT PRIMARY KEY NOT NULL,
                  "followingMovies" INTEGER NOT NULL,
                  "watchedMovies" INTEGER NOT NULL,
                  "followingSeries" INTEGER NOT NULL,
                  "watchedSeries" INTEGER NOT NULL,
                  "pausedSeries" INTEGER NOT NULL,
                  "droppedSeries" INTEGER NOT NULL
                ) STRICT
                """
            )
            .execute(db)

            try #sql(
                """
                CREATE INDEX "trackedMediaKindIndex"
                ON "trackedMedia"("kind", "tmdbID")
                """
            )
            .execute(db)

            try #sql(
                """
                CREATE INDEX "trackedGenresMediaIndex"
                ON "trackedGenres"("mediaID")
                """
            )
            .execute(db)

            try #sql(
                """
                CREATE INDEX "trackedCountriesMediaIndex"
                ON "trackedCountries"("mediaID")
                """
            )
            .execute(db)

            try #sql(
                """
                CREATE INDEX "trackedProductionCompaniesMediaIndex"
                ON "trackedProductionCompanies"("mediaID")
                """
            )
            .execute(db)

            try #sql(
                """
                CREATE INDEX "trackedEpisodesSeriesIndex"
                ON "trackedEpisodes"("seriesID", "seasonNumber", "episodeNumber")
                """
            )
            .execute(db)

            try #sql(
                """
                CREATE INDEX "watchedEpisodesSeriesIndex"
                ON "watchedEpisodes"("seriesID")
                """
            )
            .execute(db)
        }

        migrator.registerMigration("Add movie digital release date") { db in
            try #sql(
                """
                ALTER TABLE "trackedMedia"
                ADD COLUMN "digitalReleaseDate" TEXT
                """
            )
            .execute(db)
        }

        try migrator.migrate(database)
    }
}
