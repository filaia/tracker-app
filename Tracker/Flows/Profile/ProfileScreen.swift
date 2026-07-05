//
//  ProfileScreen.swift
//  Tracker
//
//  Created by Philip Zakharov on 17.05.2026.
//

import SwiftUI

struct ProfileScreen: View {
    @Environment(SQLiteTrackingRepository.self) private var tracking
    @State private var isSettingsPresented = false

    private let columns = [
        GridItem(.flexible()),
        GridItem(.flexible())
    ]

    var body: some View {
        let snapshot = tracking.profileSnapshot()
        let statistics = ProfileWatchStatistics(snapshot: snapshot)
        let summaryItems = ProfileSummaryItem.items(snapshot: snapshot)

        Form {
            Section {
                LazyVGrid(columns: columns) {
                    ForEach(ProfileStatisticItem.items(statistics: statistics)) { item in
                        GradientSummaryCard(
                            title: item.title,
                            value: item.value,
                            iconSystemName: item.iconSystemName,
                            startColor: item.startColor,
                            endColor: item.endColor
                        )
                    }
                }
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
            }

            Section {
                ForEach(summaryItems) { item in
                    NavigationLink(value: item.destination) {
                        LabeledContent {
                            Text(item.value)
                                .font(.subheadline.weight(.medium))
                                .foregroundStyle(.secondary)
                        } label: {
                            Label {
                                Text(item.title)
                            } icon: {
                                Image(systemName: item.iconSystemName)
                                    .foregroundStyle(.blue)
                            }
                        }
                    }
                }
            } header: {
                HeaderView(title: "Library", isChevronHidden: true)
                    .foregroundStyle(.primary)
            }
        }
        .navigationTitle("Profile")
        .toolbarTitleDisplayMode(.inlineLarge)
        .navigationDestination(for: ProfileDestination.self) { destination in
            ProfileMediaListScreen(destination: destination)
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    isSettingsPresented = true
                } label: {
                    Label("Settings", systemImage: "gear")
                }
            }
        }
        .sheet(isPresented: $isSettingsPresented) {
            NavigationStack {
                SettingsScreen()
            }
        }
    }
}

private struct ProfileWatchStatistics {
    let watchedMovies: Int
    let watchedEpisodes: Int
    let completedSeries: Int
    let watchTime: String

    init(snapshot: ProfileTrackingSnapshot) {
        watchedMovies = snapshot.movies.count { $0.isFollowing && $0.isWatched }
        watchedEpisodes = snapshot.series.reduce(0) { count, record in
            count + record.episodes.count { record.watchedEpisodeIDs.contains($0.id) }
        }
        completedSeries = snapshot.series.count { $0.isFullyWatched }

        let movieMinutes = snapshot.movies.reduce(0) { minutes, record in
            guard record.isFollowing, record.isWatched else {
                return minutes
            }

            return minutes + max(record.snapshot.runtime ?? 0, 0)
        }
        let episodeMinutes = snapshot.series.reduce(0) { minutes, record in
            minutes + record.episodes.reduce(0) { episodeMinutes, episode in
                guard record.watchedEpisodeIDs.contains(episode.id) else {
                    return episodeMinutes
                }

                return episodeMinutes + max(episode.runtime ?? 0, 0)
            }
        }
        watchTime = WatchTimeFormatter().string(minutes: movieMinutes + episodeMinutes)
    }
}

private struct WatchTimeFormatter {
    func string(minutes: Int) -> String {
        "\((minutes / 60).formatted())h"
    }
}

private struct ProfileStatisticItem: Identifiable {
    enum ID: Hashable {
        case movies
        case episodes
        case series
        case watchTime
    }

    let id: ID
    let title: String
    let value: String
    let iconSystemName: String
    let startColor: Color
    let endColor: Color

    static func items(statistics: ProfileWatchStatistics) -> [ProfileStatisticItem] {
        [
            ProfileStatisticItem(
                id: .movies,
                title: "Movies Watched",
                value: statistics.watchedMovies.formatted(),
                iconSystemName: "film.fill",
                startColor: .orange,
                endColor: .pink
            ),
            ProfileStatisticItem(
                id: .episodes,
                title: "Episodes Watched",
                value: statistics.watchedEpisodes.formatted(),
                iconSystemName: "play.rectangle.fill",
                startColor: .blue,
                endColor: .cyan
            ),
            ProfileStatisticItem(
                id: .series,
                title: "Series Completed",
                value: statistics.completedSeries.formatted(),
                iconSystemName: "tv.fill",
                startColor: .mint,
                endColor: .teal
            ),
            ProfileStatisticItem(
                id: .watchTime,
                title: "Watch Time",
                value: statistics.watchTime,
                iconSystemName: "clock.fill",
                startColor: .purple,
                endColor: .indigo
            )
        ]
    }
}

private struct ProfileSummaryItem: Identifiable {
    var id: ProfileDestination { destination }

    let destination: ProfileDestination
    let title: String
    let value: String
    let iconSystemName: String
}

private extension ProfileSummaryItem {
    static func items(snapshot: ProfileTrackingSnapshot) -> [ProfileSummaryItem] {
        [
            ProfileSummaryItem(
                destination: .following,
                title: "Following",
                value: "\(ProfileDestination.following.count(in: snapshot))",
                iconSystemName: "checkmark.circle"
            ),
            ProfileSummaryItem(
                destination: .watching,
                title: "Watching",
                value: "\(ProfileDestination.watching.count(in: snapshot))",
                iconSystemName: "play"
            ),
            ProfileSummaryItem(
                destination: .paused,
                title: "Paused",
                value: "\(ProfileDestination.paused.count(in: snapshot))",
                iconSystemName: "pause.fill"
            ),
            ProfileSummaryItem(
                destination: .watched,
                title: "Watched",
                value: "\(ProfileDestination.watched.count(in: snapshot))",
                iconSystemName: "checkmark"
            ),
            ProfileSummaryItem(
                destination: .dropped,
                title: "Dropped",
                value: "\(ProfileDestination.dropped.count(in: snapshot))",
                iconSystemName: "xmark"
            )
        ]
    }
}

#Preview {
    NavigationStack {
        ProfileScreen()
    }
    .environment(SQLiteTrackingRepository(database: TrackingDatabase.previewDatabase()))
}
