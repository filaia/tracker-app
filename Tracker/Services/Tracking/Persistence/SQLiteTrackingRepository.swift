//
//  SQLiteTrackingRepository.swift
//  Tracker
//
//  Created by Philip Zakharov on 01.06.2026.
//

import Foundation
import Observation
import SQLiteData

@Observable
@MainActor
final class SQLiteTrackingRepository: TrackingRepositoryProtocol {
    private var movieRecords: [TrackedMediaID: TrackedMovieRecord] = [:]
    private var seriesRecords: [TrackedMediaID: TrackedSeriesRecord] = [:]
    private var stats = TrackingStatsSnapshot()
    private let database: any DatabaseWriter
    private let selector: HomeTrackingSelector

    init(database: any DatabaseWriter, selector: HomeTrackingSelector = HomeTrackingSelector()) {
        self.database = database
        self.selector = selector
        load()
    }

    var hasTrackedMedia: Bool {
        !movieRecords.isEmpty || !seriesRecords.isEmpty
    }

    func reloadFromDatabase() {
        load()
    }

    func movieRecord(for id: TrackedMediaID) -> TrackedMovieRecord? {
        movieRecords[id]
    }

    func seriesRecord(for id: TrackedMediaID) -> TrackedSeriesRecord? {
        seriesRecords[id]
    }

    func followMovie(snapshot: TrackedMovieSnapshot, now: Date = Date()) {
        var record = movieRecords[snapshot.id] ?? TrackedMovieRecord(
            snapshot: snapshot,
            isFollowing: true,
            watchState: .notWatched,
            createdAt: now,
            updatedAt: now
        )

        record.snapshot = snapshot
        record.isFollowing = true
        record.watchState = .notWatched
        record.updatedAt = now
        saveMovie(record)
    }

    func followSeries(snapshot: TrackedSeriesSnapshot,
                      seasons: [TrackedSeasonMetadata],
                      episodes: [TrackedEpisodeMetadata],
                      now: Date = Date()) {
        let existingRecord = seriesRecords[snapshot.id]
        let record = TrackedSeriesRecord(
            snapshot: snapshot,
            userState: existingRecord?.userState == .dropped ? .following : existingRecord?.userState ?? .following,
            seasons: seasons,
            episodes: episodes,
            watchedEpisodeIDs: existingRecord?.watchedEpisodeIDs ?? [],
            lastEpisodeMarkedAt: existingRecord?.lastEpisodeMarkedAt,
            createdAt: existingRecord?.createdAt ?? now,
            updatedAt: now
        )

        saveSeries(record)
    }

    func markSeriesWatching(_ id: TrackedMediaID, now: Date = Date()) {
        guard var record = seriesRecords[id] else {
            return
        }

        record.userState = .watching
        record.updatedAt = now
        saveSeriesState(record)
    }

    func pauseSeries(_ id: TrackedMediaID, now: Date = Date()) {
        guard var record = seriesRecords[id] else {
            return
        }

        record.userState = .paused
        record.updatedAt = now
        saveSeriesState(record)
    }

    func dropSeries(_ id: TrackedMediaID, now: Date = Date()) {
        guard var record = seriesRecords[id] else {
            return
        }

        record.userState = .dropped
        record.updatedAt = now
        saveSeriesState(record)
    }

    func unfollow(_ id: TrackedMediaID) {
        do {
            try database.write { db in
                try deleteMedia(id, in: db)
            }
            reloadAndPersistStats()
        } catch {
            debugPrint("Failed to unfollow tracked media \(id.id): \(error)")
        }
    }

    func deleteAllData() {
        do {
            try database.write { db in
                try deleteAllTrackingData(in: db)
            }

            movieRecords.removeAll()
            seriesRecords.removeAll()
            stats = TrackingStatsSnapshot()
            reloadAndPersistStats()
        } catch {
            debugPrint("Failed to delete all tracking data: \(error)")
        }
    }

    func markWatched(_ id: TrackedMediaID, now: Date = Date()) {
        guard var record = movieRecords[id] else {
            return
        }

        record.isFollowing = true
        record.watchState = .watched
        record.updatedAt = now
        saveMovie(record)
    }

    func markUnwatched(_ id: TrackedMediaID, now: Date = Date()) {
        guard var record = movieRecords[id] else {
            return
        }

        record.watchState = .notWatched
        record.updatedAt = now
        saveMovie(record)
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
        record.userState = .watching
        let newEpisodeIDs = availableEpisodeIDs.subtracting(record.watchedEpisodeIDs)
        record.watchedEpisodeIDs.formUnion(newEpisodeIDs)
        if !newEpisodeIDs.isEmpty {
            record.lastEpisodeMarkedAt = now
        }
        record.updatedAt = now
        saveWatchedEpisodes(newEpisodeIDs, for: record)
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

        let watchedEpisodeIDs = episodeIDs.intersection(record.watchedEpisodeIDs)
        record.watchedEpisodeIDs.subtract(watchedEpisodeIDs)
        record.updatedAt = now
        deleteWatchedEpisodes(watchedEpisodeIDs, for: record)
    }

    func clearWatchedEpisodes(in seriesID: TrackedMediaID, now: Date = Date()) {
        guard var record = seriesRecords[seriesID] else {
            return
        }

        record.userState = .following
        record.watchedEpisodeIDs.removeAll()
        record.updatedAt = now
        deleteWatchedEpisodes(for: record)
    }

    func updateMovieSnapshotIfFollowing(_ snapshot: TrackedMovieSnapshot, now: Date = Date()) {
        guard var record = movieRecords[snapshot.id], record.isFollowing else {
            return
        }

        record.snapshot = snapshot
        record.updatedAt = now
        saveMovie(record)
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
        saveSeries(record)
    }

    func homeSnapshot(now: Date = Date()) -> HomeTrackingSnapshot {
        selector.snapshot(
            movieRecords: Array(movieRecords.values),
            seriesRecords: Array(seriesRecords.values),
            now: now
        )
    }

    func statsSnapshot() -> TrackingStatsSnapshot {
        stats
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

    private func saveMovie(_ record: TrackedMovieRecord) {
        do {
            try database.write { db in
                try upsertMovie(record, in: db)
            }
            reloadAndPersistStats()
        } catch {
            debugPrint("Failed to save tracked movie \(record.id.id): \(error)")
        }
    }

    private func saveSeries(_ record: TrackedSeriesRecord) {
        do {
            try database.write { db in
                try upsertSeries(record, in: db)
            }
            reloadAndPersistStats()
        } catch {
            debugPrint("Failed to save tracked series \(record.id.id): \(error)")
        }
    }

    private func saveSeriesState(_ record: TrackedSeriesRecord) {
        do {
            try database.write { db in
                try upsertSeries(record, in: db)
            }
            reloadAndPersistStats()
        } catch {
            debugPrint("Failed to save tracked series state \(record.id.id): \(error)")
        }
    }

    private func saveWatchedEpisodes(_ episodeIDs: Set<Int>, for record: TrackedSeriesRecord) {
        do {
            try database.write { db in
                try upsertMedia(TrackedMediaRecordRow(record: record), in: db)

                for episodeID in episodeIDs {
                    try upsertWatchedEpisode(
                        WatchedEpisodeRecordRow(
                            id: watchedEpisodeRowID(seriesID: record.id, episodeID: episodeID),
                            episodeID: episodeID,
                            seriesID: record.id.id,
                            watchedAt: record.updatedAt
                        ),
                        in: db
                    )
                }
            }
            seriesRecords[record.id] = record
            stats = computedStats()
            persistStats()
        } catch {
            debugPrint("Failed to save watched episodes for series \(record.id.id): \(error)")
        }
    }

    private func deleteWatchedEpisodes(_ episodeIDs: Set<Int>, for record: TrackedSeriesRecord) {
        do {
            try database.write { db in
                try upsertSeries(record, in: db)

                for episodeID in episodeIDs {
                    try #sql(
                        "DELETE FROM \"watchedEpisodes\" WHERE \"id\" = \(bind: watchedEpisodeRowID(seriesID: record.id, episodeID: episodeID))"
                    )
                    .execute(db)
                }
            }
            reloadAndPersistStats()
        } catch {
            debugPrint("Failed to delete watched episodes for series \(record.id.id): \(error)")
        }
    }

    private func deleteWatchedEpisodes(for record: TrackedSeriesRecord) {
        do {
            try database.write { db in
                try upsertSeries(record, in: db)
                try #sql("DELETE FROM \"watchedEpisodes\" WHERE \"seriesID\" = \(bind: record.id.id)")
                    .execute(db)
            }
            reloadAndPersistStats()
        } catch {
            debugPrint("Failed to delete watched episodes for series \(record.id.id): \(error)")
        }
    }

    private func load() {
        do {
            let mediaRows = try database.read { db in
                try TrackedMediaRecordRow.all.fetchAll(db)
            }
            let seasonRows = try database.read { db in
                try TrackedSeasonRecordRow.all.fetchAll(db)
            }
            let episodeRows = try database.read { db in
                try TrackedEpisodeRecordRow.all.fetchAll(db)
            }
            let genreRows = try database.read { db in
                try TrackedGenreRecordRow.all.fetchAll(db)
            }
            let countryRows = try database.read { db in
                try TrackedCountryRecordRow.all.fetchAll(db)
            }
            let productionCompanyRows = try database.read { db in
                try TrackedProductionCompanyRecordRow.all.fetchAll(db)
            }
            let watchedRows = try database.read { db in
                try WatchedEpisodeRecordRow.all.fetchAll(db)
            }

            let episodesBySeries = Dictionary(grouping: episodeRows, by: \.seriesID)
            let seasonsBySeries = Dictionary(grouping: seasonRows, by: \.seriesID)
            let genresByMedia = Dictionary(grouping: genreRows, by: \.mediaID)
            let countriesByMedia = Dictionary(grouping: countryRows, by: \.mediaID)
            let productionCompaniesByMedia = Dictionary(grouping: productionCompanyRows, by: \.mediaID)
            let watchedBySeries = Dictionary(grouping: watchedRows, by: \.seriesID)

            movieRecords = Dictionary(
                uniqueKeysWithValues: mediaRows.compactMap { row in
                    guard let record = TrackedMovieRecord(row: row) else {
                        return nil
                    }

                    let mediaID = row.id
                    return (
                        record.id,
                        record.updated(
                            snapshot: TrackedMovieSnapshot(
                                tmdbID: row.tmdbID,
                                title: row.title,
                                posterPath: row.posterPath,
                                backdropPath: row.backdropPath,
                                releaseDate: row.releaseDate,
                                digitalReleaseDate: row.digitalReleaseDate,
                                runtime: row.runtime,
                                tmdbStatus: row.tmdbStatus,
                                availability: record.snapshot.availability,
                                genres: genresByMedia[mediaID]?.map { TrackedGenreMetadata(row: $0, mediaID: record.id) } ?? [],
                                countries: countriesByMedia[mediaID]?.map { TrackedCountryMetadata(row: $0, mediaID: record.id) } ?? [],
                                productionCompanies: productionCompaniesByMedia[mediaID]?.map { TrackedProductionCompanyMetadata(row: $0, mediaID: record.id) } ?? [],
                                lastRefreshedAt: row.lastRefreshedAt,
                                nextRefreshAt: row.nextRefreshAt
                            )
                        )
                    )
                }
            )
            seriesRecords = Dictionary(
                uniqueKeysWithValues: mediaRows.compactMap { row in
                    guard let record = TrackedSeriesRecord(
                        row: row,
                        seasons: seasonsBySeries[row.id] ?? [],
                        episodes: episodesBySeries[row.id] ?? [],
                        watchedEpisodes: watchedBySeries[row.id] ?? [],
                        genres: genresByMedia[row.id] ?? [],
                        countries: countriesByMedia[row.id] ?? [],
                        productionCompanies: productionCompaniesByMedia[row.id] ?? []
                    ) else {
                        return nil
                    }

                    return (record.id, record)
                }
            )
            stats = computedStats()
        } catch {
            debugPrint("Failed to load tracking database: \(error)")
        }
    }

    private func reloadAndPersistStats() {
        load()
        persistStats()
    }

    private func persistStats() {
        do {
            try database.write { db in
                try upsertStats(stats, in: db)
            }
        } catch {
            debugPrint("Failed to persist tracking stats: \(error)")
        }
    }

    private func computedStats() -> TrackingStatsSnapshot {
        var snapshot = TrackingStatsSnapshot()

        for record in movieRecords.values where record.isFollowing {
            snapshot.followingMovies += 1

            if record.isWatched {
                snapshot.watchedMovies += 1
            }
        }

        for record in seriesRecords.values {
            snapshot.followingSeries += 1

            if record.userState == .dropped {
                snapshot.droppedSeries += 1
            }

            if record.userState == .paused {
                snapshot.pausedSeries += 1
            }

            if record.isFullyWatched {
                snapshot.watchedSeries += 1
            }
        }

        return snapshot
    }
}

private extension SQLiteTrackingRepository {
    func upsertMovie(_ record: TrackedMovieRecord, in db: Database) throws {
        try upsertMedia(TrackedMediaRecordRow(record: record), in: db)
        try #sql("DELETE FROM \"trackedGenres\" WHERE \"mediaID\" = \(bind: record.id.id)").execute(db)
        try #sql("DELETE FROM \"trackedCountries\" WHERE \"mediaID\" = \(bind: record.id.id)").execute(db)
        try #sql("DELETE FROM \"trackedProductionCompanies\" WHERE \"mediaID\" = \(bind: record.id.id)").execute(db)

        for genre in record.snapshot.genres {
            try upsertGenre(TrackedGenreRecordRow(genre: genre), in: db)
        }

        for country in record.snapshot.countries {
            try upsertCountry(TrackedCountryRecordRow(country: country), in: db)
        }

        for productionCompany in record.snapshot.productionCompanies {
            try upsertProductionCompany(TrackedProductionCompanyRecordRow(productionCompany: productionCompany), in: db)
        }
    }

    func upsertSeries(_ record: TrackedSeriesRecord, in db: Database) throws {
        try upsertMedia(TrackedMediaRecordRow(record: record), in: db)
        try #sql("DELETE FROM \"trackedGenres\" WHERE \"mediaID\" = \(bind: record.id.id)").execute(db)
        try #sql("DELETE FROM \"trackedCountries\" WHERE \"mediaID\" = \(bind: record.id.id)").execute(db)
        try #sql("DELETE FROM \"trackedProductionCompanies\" WHERE \"mediaID\" = \(bind: record.id.id)").execute(db)

        try #sql("DELETE FROM \"trackedSeasons\" WHERE \"seriesID\" = \(bind: record.id.id)")
            .execute(db)
        try #sql("DELETE FROM \"trackedEpisodes\" WHERE \"seriesID\" = \(bind: record.id.id)")
            .execute(db)
        try #sql("DELETE FROM \"watchedEpisodes\" WHERE \"seriesID\" = \(bind: record.id.id)")
            .execute(db)

        for season in record.seasons {
            try upsertSeason(TrackedSeasonRecordRow(season: season), in: db)
        }

        for episode in record.episodes {
            try upsertEpisode(TrackedEpisodeRecordRow(episode: episode), in: db)
        }

        for genre in record.snapshot.genres {
            try upsertGenre(TrackedGenreRecordRow(genre: genre), in: db)
        }

        for country in record.snapshot.countries {
            try upsertCountry(TrackedCountryRecordRow(country: country), in: db)
        }

        for productionCompany in record.snapshot.productionCompanies {
            try upsertProductionCompany(TrackedProductionCompanyRecordRow(productionCompany: productionCompany), in: db)
        }

        for episodeID in record.watchedEpisodeIDs {
            try upsertWatchedEpisode(
                WatchedEpisodeRecordRow(
                    id: watchedEpisodeRowID(seriesID: record.id, episodeID: episodeID),
                    episodeID: episodeID,
                    seriesID: record.id.id,
                    watchedAt: record.updatedAt
                ),
                in: db
            )
        }
    }

    func deleteMedia(_ id: TrackedMediaID, in db: Database) throws {
        try #sql("DELETE FROM \"trackedMedia\" WHERE \"id\" = \(bind: id.id)")
            .execute(db)
        try #sql("DELETE FROM \"trackedGenres\" WHERE \"mediaID\" = \(bind: id.id)").execute(db)
        try #sql("DELETE FROM \"trackedCountries\" WHERE \"mediaID\" = \(bind: id.id)").execute(db)
        try #sql("DELETE FROM \"trackedProductionCompanies\" WHERE \"mediaID\" = \(bind: id.id)").execute(db)

        guard id.kind == .series else {
            return
        }

        try #sql("DELETE FROM \"trackedSeasons\" WHERE \"seriesID\" = \(bind: id.id)")
            .execute(db)
        try #sql("DELETE FROM \"trackedEpisodes\" WHERE \"seriesID\" = \(bind: id.id)")
            .execute(db)
        try #sql("DELETE FROM \"watchedEpisodes\" WHERE \"seriesID\" = \(bind: id.id)")
            .execute(db)
    }

    func deleteAllTrackingData(in db: Database) throws {
        try #sql("DELETE FROM \"watchedEpisodes\"").execute(db)
        try #sql("DELETE FROM \"trackedEpisodes\"").execute(db)
        try #sql("DELETE FROM \"trackedSeasons\"").execute(db)
        try #sql("DELETE FROM \"trackedProductionCompanies\"").execute(db)
        try #sql("DELETE FROM \"trackedCountries\"").execute(db)
        try #sql("DELETE FROM \"trackedGenres\"").execute(db)
        try #sql("DELETE FROM \"trackedMedia\"").execute(db)
        try #sql("DELETE FROM \"trackingStats\"").execute(db)
    }

    func upsertMedia(_ row: TrackedMediaRecordRow, in db: Database) throws {
        try TrackedMediaRecordRow.upsert { row }.execute(db)
    }

    func upsertSeason(_ row: TrackedSeasonRecordRow, in db: Database) throws {
        try TrackedSeasonRecordRow.upsert { row }.execute(db)
    }

    func upsertEpisode(_ row: TrackedEpisodeRecordRow, in db: Database) throws {
        try TrackedEpisodeRecordRow.upsert { row }.execute(db)
    }

    func upsertWatchedEpisode(_ row: WatchedEpisodeRecordRow, in db: Database) throws {
        try WatchedEpisodeRecordRow.upsert { row }.execute(db)
    }

    func upsertGenre(_ row: TrackedGenreRecordRow, in db: Database) throws {
        try TrackedGenreRecordRow.upsert { row }.execute(db)
    }

    func upsertCountry(_ row: TrackedCountryRecordRow, in db: Database) throws {
        try TrackedCountryRecordRow.upsert { row }.execute(db)
    }

    func upsertProductionCompany(_ row: TrackedProductionCompanyRecordRow, in db: Database) throws {
        try TrackedProductionCompanyRecordRow.upsert { row }.execute(db)
    }

    func upsertStats(_ stats: TrackingStatsSnapshot, in db: Database) throws {
        try TrackingStatsRecordRow.upsert { TrackingStatsRecordRow(stats: stats) }.execute(db)
    }

    func watchedEpisodeRowID(seriesID: TrackedMediaID, episodeID: Int) -> String {
        "\(seriesID.id)-\(episodeID)"
    }
}

private extension TrackedMovieRecord {
    init?(row: TrackedMediaRecordRow) {
        let availabilityPolicy = MovieAvailabilityPolicy()
        let effectiveReleaseDate = availabilityPolicy.effectiveReleaseDate(
            theatricalReleaseDate: row.releaseDate,
            digitalReleaseDate: row.digitalReleaseDate,
            preference: MovieAvailabilityPreference.current
        )

        guard row.kind == TrackedMediaKind.movie.rawValue,
              let availabilityValue = row.availability,
              let availability = ReleaseAvailability(storageValue: availabilityValue, releaseDate: effectiveReleaseDate),
              let watchStateValue = row.watchState,
              let watchState = WatchState(rawValue: watchStateValue) else {
            return nil
        }

        snapshot = TrackedMovieSnapshot(
            tmdbID: row.tmdbID,
            title: row.title,
            posterPath: row.posterPath,
            backdropPath: row.backdropPath,
            releaseDate: row.releaseDate,
            digitalReleaseDate: row.digitalReleaseDate,
            runtime: row.runtime,
            tmdbStatus: row.tmdbStatus,
            availability: availability,
            genres: [],
            countries: [],
            productionCompanies: [],
            lastRefreshedAt: row.lastRefreshedAt,
            nextRefreshAt: row.nextRefreshAt
        )
        isFollowing = row.isFollowing
        self.watchState = watchState
        createdAt = row.createdAt
        updatedAt = row.updatedAt
    }

    func updated(snapshot: TrackedMovieSnapshot) -> TrackedMovieRecord {
        TrackedMovieRecord(
            snapshot: snapshot,
            isFollowing: isFollowing,
            watchState: watchState,
            createdAt: createdAt,
            updatedAt: updatedAt
        )
    }
}

private extension TrackedSeriesRecord {
    init?(row: TrackedMediaRecordRow,
          seasons: [TrackedSeasonRecordRow],
          episodes: [TrackedEpisodeRecordRow],
          watchedEpisodes: [WatchedEpisodeRecordRow],
          genres: [TrackedGenreRecordRow],
          countries: [TrackedCountryRecordRow],
          productionCompanies: [TrackedProductionCompanyRecordRow]) {
        guard row.kind == TrackedMediaKind.series.rawValue,
              let userStateValue = row.userState,
              let userState = SeriesUserState(rawValue: userStateValue) else {
            return nil
        }

        let seriesID = TrackedMediaID.series(row.tmdbID)
        let episodeMetadata = episodes.map { TrackedEpisodeMetadata(row: $0, seriesID: seriesID) }
        let episodesByID = Dictionary(uniqueKeysWithValues: episodeMetadata.map { ($0.id, $0) })

        snapshot = TrackedSeriesSnapshot(
            tmdbID: row.tmdbID,
            title: row.title,
            posterPath: row.posterPath,
            backdropPath: row.backdropPath,
            firstAirDate: row.firstAirDate,
            lastAirDate: row.lastAirDate,
            tmdbStatus: row.tmdbStatus,
            isInProduction: row.isInProduction,
            numberOfEpisodes: row.numberOfEpisodes,
            numberOfSeasons: row.numberOfSeasons,
            genres: genres.map { TrackedGenreMetadata(row: $0, mediaID: seriesID) },
            countries: countries.map { TrackedCountryMetadata(row: $0, mediaID: seriesID) },
            productionCompanies: productionCompanies.map { TrackedProductionCompanyMetadata(row: $0, mediaID: seriesID) },
            nextEpisode: row.nextEpisodeID.flatMap { episodesByID[$0] },
            lastEpisode: row.lastEpisodeID.flatMap { episodesByID[$0] },
            lastRefreshedAt: row.lastRefreshedAt,
            nextRefreshAt: row.nextRefreshAt
        )
        self.userState = userState
        self.seasons = seasons.map { TrackedSeasonMetadata(row: $0, seriesID: seriesID) }
        self.episodes = episodeMetadata
        watchedEpisodeIDs = Set(watchedEpisodes.map(\.episodeID))
        lastEpisodeMarkedAt = row.lastEpisodeMarkedAt
        createdAt = row.createdAt
        updatedAt = row.updatedAt
    }
}

private extension TrackedMediaRecordRow {
    init(record: TrackedMovieRecord) {
        id = record.id.id
        kind = record.id.kind.rawValue
        tmdbID = record.id.tmdbID
        title = record.snapshot.title
        posterPath = record.snapshot.posterPath
        backdropPath = record.snapshot.backdropPath
        releaseDate = record.snapshot.releaseDate
        digitalReleaseDate = record.snapshot.digitalReleaseDate
        runtime = record.snapshot.runtime
        firstAirDate = nil
        lastAirDate = nil
        tmdbStatus = record.snapshot.tmdbStatus
        availability = record.snapshot.availability.storageValue
        isFollowing = record.isFollowing
        watchState = record.watchState.rawValue
        userState = nil
        isInProduction = nil
        numberOfEpisodes = nil
        numberOfSeasons = nil
        nextEpisodeID = nil
        lastEpisodeID = nil
        lastEpisodeMarkedAt = nil
        createdAt = record.createdAt
        updatedAt = record.updatedAt
        lastRefreshedAt = record.snapshot.lastRefreshedAt
        nextRefreshAt = record.snapshot.nextRefreshAt
    }

    init(record: TrackedSeriesRecord) {
        id = record.id.id
        kind = record.id.kind.rawValue
        tmdbID = record.id.tmdbID
        title = record.snapshot.title
        posterPath = record.snapshot.posterPath
        backdropPath = record.snapshot.backdropPath
        releaseDate = nil
        digitalReleaseDate = nil
        runtime = nil
        firstAirDate = record.snapshot.firstAirDate
        lastAirDate = record.snapshot.lastAirDate
        tmdbStatus = record.snapshot.tmdbStatus
        availability = nil
        isFollowing = record.isFollowing
        watchState = nil
        userState = record.userState.rawValue
        isInProduction = record.snapshot.isInProduction
        numberOfEpisodes = record.snapshot.numberOfEpisodes
        numberOfSeasons = record.snapshot.numberOfSeasons
        nextEpisodeID = record.snapshot.nextEpisode?.id
        lastEpisodeID = record.snapshot.lastEpisode?.id
        lastEpisodeMarkedAt = record.lastEpisodeMarkedAt
        createdAt = record.createdAt
        updatedAt = record.updatedAt
        lastRefreshedAt = record.snapshot.lastRefreshedAt
        nextRefreshAt = record.snapshot.nextRefreshAt
    }
}

private extension TrackedSeasonRecordRow {
    init(season: TrackedSeasonMetadata) {
        id = "\(season.seriesID.id)-\(season.id)"
        tmdbID = season.id
        seriesID = season.seriesID.id
        seasonNumber = season.seasonNumber
        title = season.title
        airDate = season.airDate
        episodeCount = season.episodeCount
    }
}

private extension TrackedEpisodeRecordRow {
    init(episode: TrackedEpisodeMetadata) {
        id = "\(episode.seriesID.id)-\(episode.id)"
        tmdbID = episode.id
        seriesID = episode.seriesID.id
        seasonNumber = episode.seasonNumber
        episodeNumber = episode.episodeNumber
        title = episode.title
        airDate = episode.airDate
        stillPath = episode.stillPath
        runtime = episode.runtime
    }
}

private extension TrackingStatsRecordRow {
    init(stats: TrackingStatsSnapshot) {
        id = "default"
        followingMovies = stats.followingMovies
        watchedMovies = stats.watchedMovies
        followingSeries = stats.followingSeries
        watchedSeries = stats.watchedSeries
        pausedSeries = stats.pausedSeries
        droppedSeries = stats.droppedSeries
    }
}

private extension TrackedSeasonMetadata {
    init(row: TrackedSeasonRecordRow, seriesID: TrackedMediaID) {
        id = row.tmdbID
        self.seriesID = seriesID
        seasonNumber = row.seasonNumber
        title = row.title
        airDate = row.airDate
        episodeCount = row.episodeCount
    }
}

private extension TrackedEpisodeMetadata {
    init(row: TrackedEpisodeRecordRow, seriesID: TrackedMediaID) {
        id = row.tmdbID
        self.seriesID = seriesID
        seasonNumber = row.seasonNumber
        episodeNumber = row.episodeNumber
        title = row.title
        airDate = row.airDate
        stillPath = row.stillPath
        runtime = row.runtime
    }
}

private extension TrackedGenreMetadata {
    init(row: TrackedGenreRecordRow, mediaID: TrackedMediaID) {
        self.init(mediaID: mediaID, genreID: row.genreID, name: row.name)
    }
}

private extension TrackedCountryMetadata {
    init(row: TrackedCountryRecordRow, mediaID: TrackedMediaID) {
        self.init(mediaID: mediaID, countryCode: row.countryCode, name: row.name)
    }
}

private extension TrackedProductionCompanyMetadata {
    init(row: TrackedProductionCompanyRecordRow, mediaID: TrackedMediaID) {
        self.init(
            mediaID: mediaID,
            productionCompanyID: row.productionCompanyID,
            name: row.name,
            logoPath: row.logoPath,
            originCountry: row.originCountry
        )
    }
}

private extension TrackedGenreRecordRow {
    init(genre: TrackedGenreMetadata) {
        id = genre.id
        mediaID = genre.mediaID.id
        genreID = genre.genreID
        name = genre.name
    }
}

private extension TrackedCountryRecordRow {
    init(country: TrackedCountryMetadata) {
        id = country.id
        mediaID = country.mediaID.id
        countryCode = country.countryCode
        name = country.name
    }
}

private extension TrackedProductionCompanyRecordRow {
    init(productionCompany: TrackedProductionCompanyMetadata) {
        id = productionCompany.id
        mediaID = productionCompany.mediaID.id
        productionCompanyID = productionCompany.productionCompanyID
        name = productionCompany.name
        logoPath = productionCompany.logoPath
        originCountry = productionCompany.originCountry
    }
}

private extension ReleaseAvailability {
    var storageValue: String {
        switch self {
        case .unreleasedUnknownDate:
            "unreleasedUnknownDate"
        case .unreleased:
            "unreleased"
        case .available:
            "available"
        case .cancelled:
            "cancelled"
        case .unknown:
            "unknown"
        }
    }

    init?(storageValue: String, releaseDate: Date?) {
        switch storageValue {
        case "unreleasedUnknownDate":
            self = .unreleasedUnknownDate
        case "unreleased":
            guard let releaseDate else {
                return nil
            }

            self = .unreleased(releaseDate)
        case "available":
            self = .available
        case "cancelled":
            self = .cancelled
        case "unknown":
            self = .unknown
        default:
            return nil
        }
    }
}
