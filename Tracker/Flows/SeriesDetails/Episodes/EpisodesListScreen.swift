//
//  EpisodesListScreen.swift
//  Tracker
//
//  Created by Philip Zakharov on 30.05.2026.
//

import SwiftUI

struct EpisodesListScreen: View {
    @Environment(NetworkingManager.self) private var networking
    @Environment(SQLiteTrackingRepository.self) private var tracking

    let seriesId: Int
    let seasonNumber: Int
    let seasonTitle: String

    @State private var state: EpisodesListViewState = .loading
    @State private var selectionConfirmation: EpisodeSelectionConfirmation?
    @State private var seasonUnwatchConfirmationEpisodeIDs: Set<Int>?
    @State private var isSeasonTrackingButtonLoading = false

    var body: some View {
        let episodesList = state.episodesList ?? redactedEpisodesList

        Group {
            if state.isFailed {
                VStack(spacing: 12) {
                    Text("Unable to load episodes")
                        .font(.headline)

                    Button("Try Again") {
                        Task {
                            await fetchEpisodes()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 16) {
                        if let overview = episodesList.overview {
                            Text(overview)
                                .font(.body)
                                .foregroundStyle(.secondary)
                        }

                        TrackingButton(
                            title: seasonTrackingButtonTitle(for: episodesList),
                            imageName: seasonTrackingButtonImageName(for: episodesList),
                            isActive: isAvailableSeasonWatched(episodesList),
                            isLoading: isSeasonTrackingButtonLoading,
                            fillsWidth: true,
                            visualStyle: .hero(width: .fillsAvailable, usesActiveAppearance: false)
                        ) {
                            Task {
                                await toggleAvailableSeasonWatched(episodesList)
                            }
                        }
                        .disabled(availableSeasonEpisodeIDs(in: episodesList).isEmpty || isSeasonTrackingButtonLoading)

                        LazyVStack(spacing: 12) {
                            ForEach(episodesList.episodes) { episode in
                                let isWatched = isEpisodeWatched(episode)

                                EpisodeView(
                                    imageURL: episode.imageURL,
                                    title: episode.title,
                                    metadata: episode.metadata,
                                    overview: episode.overview,
                                    isSelected: isWatched,
                                    toggleSelection: {
                                        toggleEpisodeSelection(episode)
                                    }
                                )
                                .disabled(!isWatched && !episode.isAvailableToWatch)
                                .opacity(isWatched || episode.isAvailableToWatch ? 1 : 0.55)
                            }
                        }
                    }
                    .safeAreaPadding()
                }
                .redacted(reason: state.isLoading ? .placeholder : [])
                .allowsHitTesting(!state.isLoading)
            }
        }
        .navigationTitle(episodesList.title)
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await fetchEpisodesIfNeeded()
        }
        .alert(selectionConfirmation?.title ?? "", isPresented: isSelectionConfirmationPresented) {
            Button("Cancel", role: .cancel) {}
            Button(selectionConfirmation?.singleActionTitle ?? "Only This") {
                guard let selectionConfirmation else {
                    return
                }

                confirmOnlySelectedEpisode(selectionConfirmation)
            }
            Button(selectionConfirmation?.actionTitle ?? "Confirm") {
                guard let selectionConfirmation else {
                    return
                }

                confirm(selectionConfirmation)
            }
        } message: {
            Text(selectionConfirmation?.message ?? "")
        }
        .alert("Unmark season?", isPresented: isSeasonUnwatchConfirmationPresented) {
            Button("Cancel", role: .cancel) {}
            Button("Unmark Season", role: .destructive) {
                guard let seasonUnwatchConfirmationEpisodeIDs else {
                    return
                }

                tracking.setEpisodesUnwatched(seasonUnwatchConfirmationEpisodeIDs, in: .series(seriesId))
                self.seasonUnwatchConfirmationEpisodeIDs = nil
            }
        } message: {
            Text("All available episodes in this season will be marked as unwatched.")
        }
    }
}

private extension EpisodesListScreen {
    var isSelectionConfirmationPresented: Binding<Bool> {
        Binding {
            selectionConfirmation != nil
        } set: { isPresented in
            if !isPresented {
                selectionConfirmation = nil
            }
        }
    }

    var isSeasonUnwatchConfirmationPresented: Binding<Bool> {
        Binding {
            seasonUnwatchConfirmationEpisodeIDs != nil
        } set: { isPresented in
            if !isPresented {
                seasonUnwatchConfirmationEpisodeIDs = nil
            }
        }
    }

    var redactedEpisodesList: EpisodesList {
        EpisodesList(
            title: seasonTitle,
            overview: "Season overview placeholder text.",
            episodes: [
                SeriesEpisode.placeholder(id: 1, title: "Episode 1"),
                SeriesEpisode.placeholder(id: 2, title: "Episode 2"),
                SeriesEpisode.placeholder(id: 3, title: "Episode 3")
            ]
        )
    }

    func fetchEpisodesIfNeeded() async {
        guard state.isLoading else {
            return
        }

        await fetchEpisodes()
    }

    func fetchEpisodes() async {
        state = .loading

        do {
            let response = try await networking.fetchSeriesSeasonDetails(
                seriesId: seriesId,
                seasonNumber: seasonNumber
            )
            state = .loaded(EpisodesListMapper().map(response))
        } catch {
            state = .failed
        }
    }

    func isEpisodeWatched(_ episode: SeriesEpisode) -> Bool {
        if let record = tracking.seriesRecord(for: .series(seriesId)) {
            return record.watchedEpisodeIDs.contains(episode.id)
        }

        return false
    }

    func toggleEpisodeSelection(_ episode: SeriesEpisode) {
        let seriesID = TrackedMediaID.series(seriesId)
        let record = tracking.seriesRecord(for: seriesID)

        if let record, record.watchedEpisodeIDs.contains(episode.id) {
            unmarkEpisode(episode, in: record)
            return
        }

        guard episode.isAvailableToWatch else {
            return
        }

        guard let record else {
            if episode.hasPreviousEpisodes {
                selectionConfirmation = .markPrevious(episode)
            } else {
                Task {
                    await startWatching(episode, includesPreviousEpisodes: false)
                }
            }
            return
        }

        if !previousUnwatchedEpisodeIDs(before: episode, in: record).isEmpty {
            selectionConfirmation = .markPrevious(episode)
            return
        }

        tracking.setEpisodesWatched([episode.id], in: seriesID)
    }

    func unmarkEpisode(_ episode: SeriesEpisode, in record: TrackedSeriesRecord) {
        let followingEpisodeIDs = followingWatchedEpisodeIDs(after: episode, in: record)

        if followingEpisodeIDs.isEmpty {
            tracking.setEpisodeUnwatched(episode.id, in: record.id)
        } else {
            selectionConfirmation = .unmarkFollowing(episode)
        }
    }

    func confirm(_ confirmation: EpisodeSelectionConfirmation) {
        switch confirmation {
        case .markPrevious(let episode):
            Task {
                await startWatching(episode, includesPreviousEpisodes: true)
            }
        case .unmarkFollowing(let episode):
            unmarkEpisodeAndFollowing(episode)
        }
    }

    func confirmOnlySelectedEpisode(_ confirmation: EpisodeSelectionConfirmation) {
        switch confirmation {
        case .markPrevious(let episode):
            Task {
                await startWatching(episode, includesPreviousEpisodes: false)
            }
        case .unmarkFollowing(let episode):
            tracking.setEpisodeUnwatched(episode.id, in: .series(seriesId))
        }
    }

    func unmarkEpisodeAndFollowing(_ episode: SeriesEpisode) {
        let seriesID = TrackedMediaID.series(seriesId)

        guard let record = tracking.seriesRecord(for: seriesID) else {
            return
        }

        let episodeIDs = followingWatchedEpisodeIDs(after: episode, in: record)
            .union([episode.id])
        tracking.setEpisodesUnwatched(episodeIDs, in: seriesID)
    }

    func toggleAvailableSeasonWatched(_ episodesList: EpisodesList) async {
        guard !isSeasonTrackingButtonLoading else {
            return
        }

        let seriesID = TrackedMediaID.series(seriesId)
        let availableEpisodeIDs = availableSeasonEpisodeIDs(in: episodesList)
        let unwatchedEpisodeIDs = availableUnwatchedSeasonEpisodeIDs(in: episodesList)

        guard !availableEpisodeIDs.isEmpty else {
            return
        }

        if unwatchedEpisodeIDs.isEmpty {
            seasonUnwatchConfirmationEpisodeIDs = availableEpisodeIDs
            return
        }

        isSeasonTrackingButtonLoading = true
        defer {
            isSeasonTrackingButtonLoading = false
        }

        do {
            guard try await trackedSeriesRecord() != nil else {
                return
            }

            tracking.setEpisodesWatched(unwatchedEpisodeIDs, in: seriesID)
        } catch {
            debugPrint("Failed to mark season watched for series \(seriesId): \(error)")
        }
    }

    func startWatching(_ episode: SeriesEpisode, includesPreviousEpisodes: Bool) async {
        let seriesID = TrackedMediaID.series(seriesId)

        do {
            guard let record = try await trackedSeriesRecord() else {
                return
            }

            var episodeIDs: Set<Int> = [episode.id]

            if includesPreviousEpisodes {
                episodeIDs.formUnion(previousUnwatchedEpisodeIDs(before: episode, in: record))
            }

            tracking.setEpisodesWatched(episodeIDs, in: seriesID)
        } catch {
            debugPrint("Failed to start tracking series \(seriesId): \(error)")
        }
    }

    func trackedSeriesRecord() async throws -> TrackedSeriesRecord? {
        let seriesID = TrackedMediaID.series(seriesId)

        if tracking.seriesRecord(for: seriesID) == nil {
            try await followSeriesForEpisodeTracking()
        }

        return tracking.seriesRecord(for: seriesID)
    }

    func followSeriesForEpisodeTracking() async throws {
        let details = try await networking.fetchSeriesDetails(id: seriesId)
        let seasonDetails = try await fetchSeasonDetails(for: details)
        let payload = SeriesTrackingSnapshotMapper().map(
            details: details,
            seasonDetails: seasonDetails
        )

        tracking.followSeries(
            snapshot: payload.snapshot,
            seasons: payload.seasons,
            episodes: payload.episodes
        )
    }

    func fetchSeasonDetails(for details: TMDBSeriesDetailsResponse) async throws -> [TMDBSeriesSeasonsDetailsResponse] {
        let seasonNumbers = details.seasons?
            .compactMap(\.seasonNumber)
            .filter { $0 > 0 } ?? []
        var responses: [TMDBSeriesSeasonsDetailsResponse] = []

        for seasonNumber in seasonNumbers {
            let response = try await networking.fetchSeriesSeasonDetails(
                seriesId: seriesId,
                seasonNumber: seasonNumber
            )
            responses.append(response)
        }

        return responses
    }

    func previousUnwatchedEpisodeIDs(before episode: SeriesEpisode, in record: TrackedSeriesRecord) -> Set<Int> {
        previousEpisodeIDs(before: episode, in: record)
            .subtracting(record.watchedEpisodeIDs)
    }

    func seasonTrackingButtonTitle(for episodesList: EpisodesList) -> String {
        isAvailableSeasonWatched(episodesList) ? "Unmark Season" : "Mark Season Watched"
    }

    func seasonTrackingButtonImageName(for episodesList: EpisodesList) -> String {
        isAvailableSeasonWatched(episodesList) ? "xmark.circle.fill" : "checkmark.circle.fill"
    }

    func isAvailableSeasonWatched(_ episodesList: EpisodesList) -> Bool {
        let availableEpisodeIDs = availableSeasonEpisodeIDs(in: episodesList)

        return !availableEpisodeIDs.isEmpty && availableUnwatchedSeasonEpisodeIDs(in: episodesList).isEmpty
    }

    func availableSeasonEpisodeIDs(in episodesList: EpisodesList) -> Set<Int> {
        Set(
            episodesList.episodes
                .filter(\.isAvailableToWatch)
                .map(\.id)
        )
    }

    func availableUnwatchedSeasonEpisodeIDs(in episodesList: EpisodesList) -> Set<Int> {
        guard let record = tracking.seriesRecord(for: .series(seriesId)) else {
            return availableSeasonEpisodeIDs(in: episodesList)
        }

        return availableSeasonEpisodeIDs(in: episodesList).subtracting(record.watchedEpisodeIDs)
    }

    func followingWatchedEpisodeIDs(after episode: SeriesEpisode, in record: TrackedSeriesRecord) -> Set<Int> {
        Set(record.episodes.filter { $0.isAfter(episode) }.map(\.id))
            .intersection(record.watchedEpisodeIDs)
    }

    func previousEpisodeIDs(before episode: SeriesEpisode, in record: TrackedSeriesRecord) -> Set<Int> {
        Set(
            record.episodes
                .filter { $0.isBefore(episode) && $0.hasAired(by: Date()) }
                .map(\.id)
        )
    }
}

private enum EpisodeSelectionConfirmation {
    case markPrevious(SeriesEpisode)
    case unmarkFollowing(SeriesEpisode)

    var title: String {
        switch self {
        case .markPrevious:
            "Mark previous episodes?"
        case .unmarkFollowing:
            "Unmark following episodes?"
        }
    }

    var actionTitle: String {
        switch self {
        case .markPrevious:
            "Mark Previous"
        case .unmarkFollowing:
            "Unmark Following"
        }
    }

    var singleActionTitle: String {
        switch self {
        case .markPrevious:
            "Mark Only This"
        case .unmarkFollowing:
            "Unmark Only This"
        }
    }

    var message: String {
        switch self {
        case .markPrevious:
            "Previous episodes will also be marked as watched."
        case .unmarkFollowing:
            "This episode and following episodes will be marked as unwatched."
        }
    }
}

private extension SeriesEpisode {
    var hasPreviousEpisodes: Bool {
        seasonNumber > 1 || episodeNumber > 1
    }

    static func placeholder(id: Int, title: String) -> SeriesEpisode {
        SeriesEpisode(
            id: id,
            seasonNumber: 1,
            episodeNumber: id,
            title: title,
            airDate: nil,
            metadata: "S1 E\(id) • 45 min",
            overview: "Episode overview placeholder text.",
            imageURL: nil
        )
    }

    init(id: Int,
         seasonNumber: Int,
         episodeNumber: Int,
         title: String,
         airDate: Date?,
         metadata: String?,
         overview: String?,
         imageURL: URL?) {
        self.id = id
        self.seasonNumber = seasonNumber
        self.episodeNumber = episodeNumber
        self.title = title
        self.airDate = airDate
        self.metadata = metadata
        self.overview = overview
        self.imageURL = imageURL
    }

    var isAvailableToWatch: Bool {
        guard let airDate else {
            return false
        }

        let calendar = Calendar.current
        return calendar.startOfDay(for: airDate) <= calendar.startOfDay(for: Date())
    }
}

private extension TrackedEpisodeMetadata {
    func isBefore(_ episode: SeriesEpisode) -> Bool {
        if seasonNumber != episode.seasonNumber {
            return seasonNumber < episode.seasonNumber
        }

        return episodeNumber < episode.episodeNumber
    }

    func isAfter(_ episode: SeriesEpisode) -> Bool {
        if seasonNumber != episode.seasonNumber {
            return seasonNumber > episode.seasonNumber
        }

        return episodeNumber > episode.episodeNumber
    }
}

private enum EpisodesListViewState {
    case loading
    case loaded(EpisodesList)
    case failed

    var episodesList: EpisodesList? {
        guard case .loaded(let episodesList) = self else {
            return nil
        }

        return episodesList
    }

    var isLoading: Bool {
        guard case .loading = self else {
            return false
        }

        return true
    }

    var isFailed: Bool {
        guard case .failed = self else {
            return false
        }

        return true
    }
}

#Preview("Loaded") {
    NavigationStack {
        EpisodesListScreen(seriesId: 1396, seasonNumber: 1, seasonTitle: "Season 1")
            .environment(NetworkingManager(service: MockTMDBNetworkingService()))
            .environment(SQLiteTrackingRepository(database: TrackingDatabase.previewDatabase()))
    }
}

#Preview("Loading") {
    NavigationStack {
        EpisodesListScreen(seriesId: 1396, seasonNumber: 1, seasonTitle: "Season 1")
            .environment(NetworkingManager(service: MockTMDBNetworkingService(scenario: .loading)))
            .environment(SQLiteTrackingRepository(database: TrackingDatabase.previewDatabase()))
    }
}

#Preview("Failed") {
    NavigationStack {
        EpisodesListScreen(seriesId: 1396, seasonNumber: 1, seasonTitle: "Season 1")
            .environment(NetworkingManager(service: MockTMDBNetworkingService(scenario: .failure(.invalidResponse))))
            .environment(SQLiteTrackingRepository(database: TrackingDatabase.previewDatabase()))
    }
}
