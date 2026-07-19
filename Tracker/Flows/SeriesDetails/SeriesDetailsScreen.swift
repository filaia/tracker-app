//
//  SeriesDetailsScreen.swift
//  Tracker
//
//  Created by Philip Zakharov on 30.05.2026.
//

import SwiftUI

struct SeriesDetailsScreen: View {
    @Environment(NetworkingManager.self) private var networking
    @Environment(SQLiteTrackingRepository.self) private var tracking

    let seriesId: Int
    @State private var state: SeriesDetailsViewState = .loading
    @State private var latestResponse: TMDBSeriesDetailsResponse?
    @State private var isSeriesProgressResetConfirmationPresented = false
    @State private var pendingSeriesProgressResetID: TrackedMediaID?
    @State private var isSeriesStatusChangeConfirmationPresented = false
    @State private var pendingSeriesStatusChange: SeriesStatusChange?
    @State private var pendingUnfollowID: TrackedMediaID?
    @State private var pendingTrackingAction: SeriesTrackingAction?
    @State private var trackingMenuFeedbackTrigger = false

    var body: some View {
        let series = state.series ?? redactedSeries

        VStack {
            if state.isFailed {
                VStack(spacing: 12) {
                    Text("Unable to load series details")
                        .font(.headline)

                    Button("Try Again") {
                        Task {
                            await fetchSeriesDetails()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    EntityHeaderView(imageUrl: series.headerImageURL) {
                        VStack(spacing: 8) {
                            Text(series.title)
                                .textSelection(.enabled)
                                .font(.largeTitle.weight(.bold))
                                .foregroundStyle(.white)
                                .lineLimit(3)

                            if let tagline = series.tagline {
                                Text(tagline)
                                    .font(.title3.weight(.medium))
                                    .foregroundStyle(.white.opacity(0.9))
                            }

                            if !series.heroMetadata.isEmpty {
                                Text(series.heroMetadata)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(.white.opacity(0.8))
                            }

                            trackingActions(series)
                        }
                        .multilineTextAlignment(.center)
                    }

                    if let overview = series.overview {
                        VStack(alignment: .leading) {
                            Text(overview)
                                .textSelection(.enabled)
                                .font(.callout)
                                .lineSpacing(2)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .safeAreaPadding()
                    }

                    SeriesDetailsMetadataView(items: series.detailsItems)

                    if !series.seasons.isEmpty {
                        HeaderView(title: "Seasons") {
                            ScrollView(.horizontal, showsIndicators: false) {
                                LazyHStack(alignment: .top, spacing: 16) {
                                    ForEach(series.seasons) { season in
                                        seasonItem(season, seriesID: series.id)
                                    }
                                }
                            }
                        }
                        .safeAreaPadding(.horizontal)
                    }
                    
                    if !series.cast.isEmpty {
                        HeaderView(title: "Cast") {
                            horizontalPeopleList(series.cast)
                        }
                        .safeAreaPadding(.horizontal)
                    }

                    if !series.crew.isEmpty {
                        HeaderView(title: "Crew") {
                            horizontalPeopleList(series.crew)
                        }
                        .safeAreaPadding(.horizontal)
                    }

                    if !series.recommendedSeries.isEmpty {
                        HeaderView(title: "Recommended Series") {
                            ScrollView(.horizontal, showsIndicators: false) {
                                LazyHStack(alignment: .top, spacing: 16) {
                                    ForEach(series.recommendedSeries) { recommendation in
                                        NavigationLink {
                                            SeriesDetailsScreen(seriesId: recommendation.id)
                                        } label: {
                                            EntityRow(url: recommendation.imageURL, title: recommendation.title)
                                                .frame(width: 120, height: 180)
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                        .safeAreaPadding(.horizontal)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .ignoresSafeArea(edges: .top)
                .redacted(reason: state.isLoading ? .placeholder : [])
                .allowsHitTesting(!state.isLoading)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.selection, trigger: trackingMenuFeedbackTrigger)
        .alert("Clear watched episodes?", isPresented: $isSeriesProgressResetConfirmationPresented) {
            Button("Clear", role: .destructive) {
                guard let pendingSeriesProgressResetID else {
                    return
                }

                tracking.clearWatchedEpisodes(in: pendingSeriesProgressResetID)
                self.pendingSeriesProgressResetID = nil
            }

            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This will remove all watched episodes for this series.")
        }
        .alert(
            pendingSeriesStatusChange?.title ?? "Update series status?",
            isPresented: $isSeriesStatusChangeConfirmationPresented
        ) {
            Button(pendingSeriesStatusChange?.confirmationTitle ?? "Update", role: .destructive) {
                applyPendingSeriesStatusChange()
            }

            Button("Cancel", role: .cancel) {
                pendingSeriesStatusChange = nil
            }
        } message: {
            Text(pendingSeriesStatusChange?.message ?? "")
        }
        .alert("Unfollow series?", isPresented: isUnfollowConfirmationPresented) {
            Button("Unfollow", role: .destructive) {
                confirmUnfollow()
            }

            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This will remove the series and all watched episode progress.")
        }
        .task {
            await fetchSeriesDetailsIfNeeded()
        }
        .toolbar {
            if let trailerURL = series.trailerURL {
                ToolbarItem(placement: .topBarTrailing) {
                    TrailerToolbarButton(url: trailerURL)
                }
            }
        }
    }
}

private struct SeriesDetailsMetadataView: View {
    let items: [DetailItem]

    private let metricTitles = [
        "Rating",
        "Status",
        "First Aired",
        "Next Episode",
        "Final Episode",
        "Country",
        "Seasons",
        "Episodes",
        "Network"
    ]

    private var metrics: [DetailItem] {
        let ordered = metricTitles.compactMap { title in
            items.first { $0.title == title }
        }
        let remaining = items.filter { !metricTitles.contains($0.title) }
        return ordered + remaining
    }

    var body: some View {
        if !metrics.isEmpty {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 28) {
                    ForEach(metrics) { item in
                        metric(item)
                    }
                }
            }
            .scrollClipDisabled()
            .safeAreaPadding(.horizontal)
            .padding(.vertical, 16)
            .overlay(alignment: .top) {
                Divider()
            }
            .overlay(alignment: .bottom) {
                Divider()
            }
            .overlay(alignment: .trailing) {
                LinearGradient(
                    colors: [.clear, Color(uiColor: .systemBackground)],
                    startPoint: .leading,
                    endPoint: .trailing
                )
                .frame(width: 28)
                .allowsHitTesting(false)
            }
        }
    }

    private func metric(_ item: DetailItem) -> some View {
        VStack(spacing: 6) {
            Text(item.title.uppercased())
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .multilineTextAlignment(.center)

            Text(item.value)
                .font(.title2.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
        }
        .fixedSize(horizontal: true, vertical: false)
        .accessibilityElement(children: .combine)
    }
}

private enum SeriesStatusChange {
    case paused(TrackedMediaID)
    case dropped(TrackedMediaID)

    var title: String {
        switch self {
        case .paused:
            "Pause series?"
        case .dropped:
            "Drop series?"
        }
    }

    var message: String {
        switch self {
        case .paused:
            "This series will be removed from Upcoming and Available until you resume watching."
        case .dropped:
            "This series will be removed from Upcoming and Available."
        }
    }

    var confirmationTitle: String {
        switch self {
        case .paused:
            "Pause"
        case .dropped:
            "Drop"
        }
    }
}

private enum SeriesTrackingAction {
    case follow
    case watch
}

private extension SeriesDetailsScreen {
    var isUnfollowConfirmationPresented: Binding<Bool> {
        Binding {
            pendingUnfollowID != nil
        } set: { isPresented in
            if !isPresented {
                pendingUnfollowID = nil
            }
        }
    }

    var redactedSeries: SeriesDetails {
        SeriesDetails(
            id: 0,
            title: "Series Title",
            tagline: "Series tagline",
            overview: "Series overview placeholder text that spans multiple words and lines.",
            firstAirDate: nil,
            genres: [],
            countries: [],
            productionCompanies: [],
            heroMetadata: "May 31, 2026 • Drama • 3 seasons",
            headerImageURL: nil,
            trailerURL: nil,
            detailsItems: [
                DetailItem(title: "Rating", value: "8.0"),
                DetailItem(title: "Status", value: "Ended"),
                DetailItem(title: "First Aired", value: "Jan 20, 2008"),
                DetailItem(title: "Country", value: "USA"),
                DetailItem(title: "Seasons", value: "3"),
                DetailItem(title: "Episodes", value: "24"),
                DetailItem(title: "Network", value: "Network")
            ],
            cast: [],
            crew: [],
            seasons: [],
            recommendedSeries: []
        )
    }

    func fetchSeriesDetailsIfNeeded() async {
        guard state.isLoading else {
            return
        }

        await fetchSeriesDetails()
    }

    func fetchSeriesDetails() async {
        state = .loading

        do {
            let response = try await networking.fetchSeriesDetails(id: seriesId)
            latestResponse = response
            state = .loaded(SeriesDetailsMapper().map(response))
        } catch {
            state = .failed
        }
    }

    @ViewBuilder
    func trackingActions(_ series: SeriesDetails) -> some View {
        if let record = tracking.seriesRecord(for: .series(series.id)), record.isFollowing {
            TrackingActionsRow {
                TrackingButton(
                    title: "Following",
                    imageName: "checkmark",
                    isActive: true,
                    visualStyle: .hero(collapsesWhenActive: true)
                ) {
                    pendingUnfollowID = record.id
                }

                if record.userState == .paused {
                    TrackingMenuButton(
                        title: "Paused",
                        imageName: "pause.fill",
                        style: .paused
                    ) {
                        TrackingMenuItem("Resume Watching", systemImage: "play.fill") {
                            performTrackingMenuAction {
                                tracking.markSeriesWatching(record.id)
                            }
                        }

                        TrackingMenuItem("Drop", systemImage: "xmark", role: .destructive) {
                            performTrackingMenuAction {
                                pendingSeriesStatusChange = .dropped(record.id)
                                isSeriesStatusChangeConfirmationPresented = true
                            }
                        }
                    }
                } else if record.userState == .dropped {
                    TrackingMenuButton(
                        title: "Dropped",
                        imageName: "xmark",
                        style: .dropped
                    ) {
                        TrackingMenuItem("Resume Watching", systemImage: "play.fill") {
                            performTrackingMenuAction {
                                tracking.markSeriesWatching(record.id)
                            }
                        }
                    }
                } else if isEndedAndFullyWatched(record) {
                    TrackingMenuButton(
                        title: "Watched",
                        imageName: "checkmark.circle.fill",
                        style: .active
                    ) {
                        TrackingMenuItem("Clear watched episodes", systemImage: "trash", role: .destructive) {
                            performTrackingMenuAction {
                                pendingSeriesProgressResetID = record.id
                                isSeriesProgressResetConfirmationPresented = true
                            }
                        }
                    }
                } else if record.userState == .watching {
                    TrackingMenuButton(
                        title: "Watching",
                        imageName: "play.fill",
                        style: .active
                    ) {
                        TrackingMenuItem("Mark all as watched", systemImage: "checkmark.circle.fill") {
                            performTrackingMenuAction {
                                tracking.markAllEpisodesWatched(in: record.id)
                            }
                        }

                        TrackingMenuItem("Pause", systemImage: "pause.fill") {
                            performTrackingMenuAction {
                                pendingSeriesStatusChange = .paused(record.id)
                                isSeriesStatusChangeConfirmationPresented = true
                            }
                        }

                        TrackingMenuItem("Drop", systemImage: "xmark", role: .destructive) {
                            performTrackingMenuAction {
                                pendingSeriesStatusChange = .dropped(record.id)
                                isSeriesStatusChangeConfirmationPresented = true
                            }
                        }
                    }
                } else {
                    TrackingButton(
                        title: watchButtonTitle(for: record),
                        imageName: watchButtonImageName(for: record),
                        isActive: false,
                        fillsWidth: true,
                        visualStyle: .hero(width: .fixedAction)
                    ) {
                        tracking.markSeriesWatching(record.id)
                    }
                    .disabled(!series.isAvailableToWatch)
                }
            }
        } else {
            TrackingActionsRow {
                TrackingButton(
                    title: "Follow",
                    imageName: "plus",
                    isActive: false,
                    isLoading: pendingTrackingAction == .follow,
                    visualStyle: .hero(collapsesWhenActive: true)
                ) {
                    performTrackingAction(.follow)
                }
                .disabled(pendingTrackingAction == .watch)

                TrackingButton(
                    title: "Watch",
                    imageName: "play.fill",
                    isActive: false,
                    isLoading: pendingTrackingAction == .watch,
                    fillsWidth: true,
                    visualStyle: .hero(width: .fixedAction)
                ) {
                    performTrackingAction(.watch)
                }
                .disabled(!series.isAvailableToWatch || pendingTrackingAction == .follow)
            }
        }
    }

    func performTrackingAction(_ action: SeriesTrackingAction) {
        guard pendingTrackingAction == nil else {
            return
        }

        pendingTrackingAction = action

        Task {
            switch action {
            case .follow:
                await followSeries()
            case .watch:
                await startWatchingSeries()
            }

            pendingTrackingAction = nil
        }
    }

    func performTrackingMenuAction(_ action: () -> Void) {
        trackingMenuFeedbackTrigger.toggle()
        withAnimation(.spring(response: 0.36, dampingFraction: 0.78)) {
            action()
        }
    }

    func watchButtonTitle(for record: TrackedSeriesRecord) -> String {
        if isEndedAndFullyWatched(record) {
            return "Watched"
        }

        return record.userState == .watching ? "Watching" : "Watch"
    }

    func confirmUnfollow() {
        guard let pendingUnfollowID else {
            return
        }

        withAnimation(.spring(response: 0.36, dampingFraction: 0.78)) {
            tracking.unfollow(pendingUnfollowID)
        }
        self.pendingUnfollowID = nil
    }

    func applyPendingSeriesStatusChange() {
        guard let pendingSeriesStatusChange else {
            return
        }

        switch pendingSeriesStatusChange {
        case .paused(let id):
            withAnimation(.spring(response: 0.36, dampingFraction: 0.78)) {
                tracking.pauseSeries(id)
            }
        case .dropped(let id):
            withAnimation(.spring(response: 0.36, dampingFraction: 0.78)) {
                tracking.dropSeries(id)
            }
        }

        self.pendingSeriesStatusChange = nil
    }

    func watchButtonImageName(for record: TrackedSeriesRecord) -> String {
        isEndedAndFullyWatched(record) ? "checkmark.circle.fill" : "play.fill"
    }

    func isEndedAndFullyWatched(_ record: TrackedSeriesRecord) -> Bool {
        guard record.snapshot.tmdbStatus?.localizedCaseInsensitiveCompare("Ended") == .orderedSame,
              !record.episodes.isEmpty else {
            return false
        }

        let episodeIDs = Set(record.episodes.map(\.id))
        return episodeIDs.isSubset(of: record.watchedEpisodeIDs)
    }

    func followSeries() async {
        guard let latestResponse else {
            return
        }

        let seasonNumbers = latestResponse.seasons?
            .compactMap(\.seasonNumber)
            .filter { $0 > 0 } ?? []

        do {
            let seasonDetails = try await fetchSeasonDetails(seasonNumbers)
            let payload = SeriesTrackingSnapshotMapper().map(
                details: latestResponse,
                seasonDetails: seasonDetails
            )
            withAnimation(.spring(response: 0.36, dampingFraction: 0.78)) {
                tracking.followSeries(
                    snapshot: payload.snapshot,
                    seasons: payload.seasons,
                    episodes: payload.episodes
                )
            }
        } catch {
            debugPrint("Failed to follow series \(seriesId): \(error)")
        }
    }

    func startWatchingSeries() async {
        await followSeries()

        let id = TrackedMediaID.series(seriesId)
        guard tracking.seriesRecord(for: id) != nil else {
            return
        }

        withAnimation(.spring(response: 0.36, dampingFraction: 0.78)) {
            tracking.markSeriesWatching(id)
        }
    }

    func fetchSeasonDetails(_ seasonNumbers: [Int]) async throws -> [TMDBSeriesSeasonsDetailsResponse] {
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

    func horizontalPeopleList(_ people: [MoviePersonCredit]) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(alignment: .top, spacing: 16) {
                ForEach(people) { person in
                    personCard(person)
                }
            }
        }
    }

    @ViewBuilder
    func personCard(_ person: MoviePersonCredit) -> some View {
        NavigationLink {
            PersonDetailsScreen(personId: person.personId)
        } label: {
            personCardContent(person)
        }
        .buttonStyle(.plain)
    }

    func personCardContent(_ person: MoviePersonCredit) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            EntityRow(url: person.imageURL, title: person.name)
                .frame(width: 120, height: 180)

            Text(person.name)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(2)

            if let subtitle = person.subtitle {
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .frame(width: 120, alignment: .leading)
        .contentShape(Rectangle())
    }

    func seasonCard(_ season: SeriesSeason, progress: SeasonWatchProgress) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            EntityRow(url: season.imageURL, title: season.title)
                .frame(width: 120, height: 180)
                .overlay(alignment: .topTrailing) {
                    Image(systemName: progress.symbolSystemName)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.white)
                        .environment(\.colorScheme, .light)
                        .frame(width: 32, height: 32)
                }

            Text(season.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(2)

            Text(season.subtitle)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(2)
        }
        .frame(width: 120, alignment: .leading)
    }

    @ViewBuilder
    func seasonItem(_ season: SeriesSeason, seriesID: Int) -> some View {
        let record = tracking.seriesRecord(for: .series(seriesID))
        let progress = SeasonWatchProgress(season: season, record: record)

        if season.availability.allowsEpisodeNavigation {
            NavigationLink {
                EpisodesListScreen(
                    seriesId: seriesID,
                    seasonNumber: season.seasonNumber,
                    seasonTitle: season.title
                )
            } label: {
                seasonCard(season, progress: progress)
            }
            .buttonStyle(.plain)
        } else {
            seasonCard(season, progress: progress)
                .opacity(0.65)
        }
    }
}

private extension SeriesDetails {
    var isAvailableToWatch: Bool {
        guard let firstAirDate else {
            return false
        }

        let calendar = Calendar.current
        return calendar.startOfDay(for: firstAirDate) <= calendar.startOfDay(for: Date())
    }
}

private enum SeriesDetailsViewState {
    case loading
    case loaded(SeriesDetails)
    case failed

    var series: SeriesDetails? {
        guard case .loaded(let series) = self else {
            return nil
        }

        return series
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
    SeriesDetailsScreen(seriesId: TMDBSeriesDetailsResponse.example.id)
        .environment(NetworkingManager(service: MockTMDBNetworkingService()))
        .environment(SQLiteTrackingRepository(database: TrackingDatabase.previewDatabase()))
}

#Preview("Loading") {
    SeriesDetailsScreen(seriesId: TMDBSeriesDetailsResponse.example.id)
        .environment(NetworkingManager(service: MockTMDBNetworkingService(scenario: .loading)))
        .environment(SQLiteTrackingRepository(database: TrackingDatabase.previewDatabase()))
}

#Preview("Failed") {
    SeriesDetailsScreen(seriesId: TMDBSeriesDetailsResponse.example.id)
        .environment(NetworkingManager(service: MockTMDBNetworkingService(scenario: .failure(.invalidResponse))))
        .environment(SQLiteTrackingRepository(database: TrackingDatabase.previewDatabase()))
}
