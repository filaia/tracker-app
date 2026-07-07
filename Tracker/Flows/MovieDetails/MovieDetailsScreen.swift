//
//  MovieDetailsScreen.swift
//  Tracker
//
//  Created by Philip Zakharov on 23.05.2026.
//

import SwiftUI

struct MovieDetailsScreen: View {
    @Environment(NetworkingManager.self) private var networking
    @Environment(SQLiteTrackingRepository.self) private var tracking

    let movieId: Int
    @State private var state: MovieDetailsViewState = .loading
    @State private var pendingUnfollowID: TrackedMediaID?

    var body: some View {
        let movie = state.movie ?? redactedMovie

        VStack {
            if state.isFailed {
                VStack(spacing: 12) {
                    Text("Unable to load movie details")
                        .font(.headline)
                    
                    Button("Try Again") {
                        Task {
                            await fetchMovieDetails()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    EntityHeaderView(imageUrl: movie.headerImageURL) {
                        VStack(spacing: 8) {
                            Text(movie.title)
                                .textSelection(.enabled)
                                .font(.largeTitle.weight(.bold))
                                .foregroundStyle(.white)
                                .lineLimit(3)
                            
                            if let tagline = movie.tagline {
                                Text(tagline)
                                    .font(.title3.weight(.medium))
                                    .foregroundStyle(.white.opacity(0.9))
                            }
                            
                            if !movie.heroMetadata.isEmpty {
                                Text(movie.heroMetadata)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(.white.opacity(0.8))
                            }

                            trackingActions(movie)

                        }
                        .multilineTextAlignment(.center)
                    }

                    if let overview = movie.overview {
                        VStack(alignment: .leading) {
                            Text(overview)
                                .textSelection(.enabled)
                                .font(.body)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .safeAreaPadding()
                    }
                    
                    Divider()
                    
                    EntityDetailsSectionListStyle(items: movie.detailsItems)
                    
                    if !movie.cast.isEmpty {
                        HeaderView(title: "Cast") {
                            ScrollView(.horizontal, showsIndicators: false) {
                                LazyHStack(alignment: .top, spacing: 16) {
                                    ForEach(movie.cast) { person in
                                        personCard(person)
                                    }
                                }
                            }
                        }
                        .safeAreaPadding(.horizontal)
                    }
                    
                    if !movie.crew.isEmpty {
                        HeaderView(title: "Crew") {
                            ScrollView(.horizontal, showsIndicators: false) {
                                LazyHStack(alignment: .top, spacing: 16) {
                                    ForEach(movie.crew) { person in
                                        personCard(person)
                                    }
                                }
                            }
                        }
                        .safeAreaPadding(.horizontal)
                    }
                    
                    if !movie.recommendedMovies.isEmpty {
                        HeaderView(title: "Recommended Movies") {
                            ScrollView(.horizontal, showsIndicators: false) {
                                LazyHStack(alignment: .top, spacing: 16) {
                                    ForEach(movie.recommendedMovies) { recommendation in
                                        NavigationLink {
                                            MovieDetailsScreen(movieId: recommendation.id)
                                        } label: {
                                            EntityRow(url: recommendation.imageURL, title: recommendation.title)
                                                .frame(width: 120)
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
        .task {
            await fetchMovieDetailsIfNeeded()
        }
        .alert("Unfollow movie?", isPresented: isUnfollowConfirmationPresented) {
            Button("Unfollow", role: .destructive) {
                confirmUnfollow()
            }

            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This will remove the movie and its watched progress.")
        }
        .toolbar {
            if let trailerURL = movie.trailerURL {
                ToolbarItem(placement: .topBarTrailing) {
                    TrailerToolbarButton(url: trailerURL)
                }
            }
        }
    }
}

private extension MovieDetailsScreen {
    var isUnfollowConfirmationPresented: Binding<Bool> {
        Binding {
            pendingUnfollowID != nil
        } set: { isPresented in
            if !isPresented {
                pendingUnfollowID = nil
            }
        }
    }

    var redactedMovie: MovieDetails {
        MovieDetails(
            id: 0,
            title: "Movie Title",
            tagline: "Movie tagline",
            overview: "Movie overview placeholder text that spans multiple words and lines.",
            posterPath: nil,
            backdropPath: nil,
            releaseDateText: "2026-05-31",
            digitalReleaseDate: nil,
            runtime: 120,
            statusText: "Released",
            genres: [],
            countries: [],
            productionCompanies: [],
            heroMetadata: "May 31, 2026 • Action • 120 min",
            headerImageURL: nil,
            trailerURL: nil,
            detailsItems: [
                DetailItem(title: "Vote", value: "8.0"),
                DetailItem(title: "Country", value: "United States"),
                DetailItem(title: "Digital Release", value: "Jun 6, 2000"),
                DetailItem(title: "Budget", value: "$100,000,000"),
                DetailItem(title: "Revenue", value: "$300,000,000")
            ],
            cast: [],
            crew: [],
            recommendedMovies: []
        )
    }

    func fetchMovieDetailsIfNeeded() async {
        guard state.isLoading else {
            return
        }

        await fetchMovieDetails()
    }

    func fetchMovieDetails() async {
        state = .loading

        do {
            let response = try await networking.fetchMovieDetails(id: movieId)
            let digitalReleaseDate = await fetchDigitalReleaseDate(movieID: movieId)
            tracking.updateMovieSnapshotIfFollowing(
                MovieTrackingSnapshotMapper().map(
                    response,
                    digitalReleaseDate: digitalReleaseDate
                )
            )
            state = .loaded(
                MovieDetailsMapper().map(
                    response,
                    digitalReleaseDate: digitalReleaseDate
                )
            )
        } catch {
            state = .failed
        }
    }

    func fetchDigitalReleaseDate(movieID: Int) async -> Date? {
        do {
            let response = try await networking.fetchMovieReleaseDates(id: movieID)
            return MovieDigitalReleaseDateResolver().digitalReleaseDate(from: response)
        } catch {
            debugPrint("Failed to fetch movie release dates \(movieID): \(error)")
            return nil
        }
    }

    @ViewBuilder
    func trackingActions(_ movie: MovieDetails) -> some View {
        if let record = tracking.movieRecord(for: .movie(movie.id)), record.isFollowing {
            TrackingActionsRow {
                TrackingButton(
                    title: "Following",
                    imageName: "checkmark",
                    isActive: true,
                    visualStyle: .hero(collapsesWhenActive: true)
                ) {
                    pendingUnfollowID = record.id
                }

                if record.isWatched {
                    TrackingMenuButton(
                        title: "Watched",
                        imageName: "checkmark.circle.fill",
                        style: .active
                    ) {
                        TrackingMenuItem("Mark as unwatched", systemImage: "arrow.uturn.backward") {
                            tracking.markUnwatched(record.id)
                        }
                    }
                } else {
                    TrackingButton(
                        title: "Watch",
                        imageName: "play.fill",
                        isActive: false,
                        fillsWidth: true,
                        visualStyle: .hero(width: .fixedAction)
                    ) {
                        tracking.markWatched(record.id)
                    }
                    .disabled(!movie.isAvailableToWatch)
                }
            }
        } else {
            TrackingActionsRow {
                TrackingButton(
                    title: "Follow",
                    imageName: "plus",
                    isActive: false,
                    visualStyle: .hero(collapsesWhenActive: true)
                ) {
                    follow(movie)
                }

                TrackingButton(
                    title: "Watch",
                    imageName: "play.fill",
                    isActive: false,
                    fillsWidth: true,
                    visualStyle: .hero(width: .fixedAction)
                ) {
                    markWatched(movie)
                }
                .disabled(!movie.isAvailableToWatch)
            }
        }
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

    func follow(_ movie: MovieDetails) {
        guard case .loaded(let movie) = state else {
            return
        }

        withAnimation(.spring(response: 0.36, dampingFraction: 0.78)) {
            tracking.followMovie(snapshot: movie.trackingSnapshot)
        }
    }

    func markWatched(_ movie: MovieDetails) {
        follow(movie)
        withAnimation(.spring(response: 0.36, dampingFraction: 0.78)) {
            tracking.markWatched(.movie(movie.id))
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
}

private extension MovieDetails {
    var isAvailableToWatch: Bool {
        trackingSnapshot.availability == .available
    }

    var trackingSnapshot: TrackedMovieSnapshot {
        let releaseDate = TMDBDateParser().date(from: releaseDateText)
        let now = Date()
        let availability = MovieAvailabilityPolicy().availability(
            status: statusText,
            releaseDate: releaseDate,
            digitalReleaseDate: digitalReleaseDate,
            preference: MovieAvailabilityPreference.current,
            now: now
        )

        return TrackedMovieSnapshot(
            tmdbID: id,
            title: title,
            posterPath: posterPath,
            backdropPath: backdropPath,
            releaseDate: releaseDate,
            digitalReleaseDate: digitalReleaseDate,
            runtime: runtime,
            tmdbStatus: statusText,
            availability: availability,
            genres: genres,
            countries: countries,
            productionCompanies: productionCompanies,
            lastRefreshedAt: now,
            nextRefreshAt: now.addingTimeInterval(60 * 60 * 24)
        )
    }
}

private enum MovieDetailsViewState {
    case loading
    case loaded(MovieDetails)
    case failed

    var movie: MovieDetails? {
        guard case .loaded(let movie) = self else {
            return nil
        }

        return movie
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
    MovieDetailsScreen(movieId: TMDBMovieDetailsResponse.example.id)
        .environment(NetworkingManager(service: MockTMDBNetworkingService()))
        .environment(SQLiteTrackingRepository(database: TrackingDatabase.previewDatabase()))
}

#Preview("Loading") {
    MovieDetailsScreen(movieId: TMDBMovieDetailsResponse.example.id)
        .environment(NetworkingManager(service: MockTMDBNetworkingService(scenario: .loading)))
        .environment(SQLiteTrackingRepository(database: TrackingDatabase.previewDatabase()))
}

#Preview("Failed") {
    MovieDetailsScreen(movieId: TMDBMovieDetailsResponse.example.id)
        .environment(NetworkingManager(service: MockTMDBNetworkingService(scenario: .failure(.invalidResponse))))
        .environment(SQLiteTrackingRepository(database: TrackingDatabase.previewDatabase()))
}
