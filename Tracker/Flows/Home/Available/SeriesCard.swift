//
//  SeriesCard.swift
//  Tracker
//
//  Created by Philip Zakharov on 01.06.2026.
//

import SwiftUI

struct SeriesCard: View {
    let imageUrl: URL?
    let item: SeriesHomeItem
    let openDetails: () -> Void
    let markEpisodeWatched: (TrackedEpisodeMetadata) -> Void

    init(imageUrl: URL?,
         item: SeriesHomeItem,
         openDetails: @escaping () -> Void = {},
         markEpisodeWatched: @escaping (TrackedEpisodeMetadata) -> Void = { _ in }) {
        self.imageUrl = imageUrl
        self.item = item
        self.openDetails = openDetails
        self.markEpisodeWatched = markEpisodeWatched
    }

    var body: some View {
        VStack(spacing: 0) {
            poster
            episodeSection
        }
        .background(.background)
        .clipShape(RoundedRectangle(cornerRadius: Constants.cornerRadius))
        .overlay {
            RoundedRectangle(cornerRadius: Constants.cornerRadius)
                .stroke(.gray.opacity(0.25), lineWidth: 1)
        }
    }

    private var poster: some View {
        ZStack(alignment: .bottom) {
            RemoteImage(url: imageUrl, contentMode: .fit) {
                placeholder
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .aspectRatio(16 / 9, contentMode: .fit)
            .contentShape(RoundedRectangle(cornerRadius: Constants.cornerRadius))
            .onTapGesture(perform: openDetails)

            overlayContent
                .padding(.bottom, -8)
                .bottomGradientOverlay()
        }
    }

    private var placeholder: some View {
        ZStack {
            RoundedRectangle(cornerRadius: Constants.cornerRadius)
                .fill(.gray.opacity(0.12))

            Image(systemName: "tv")
                .font(.system(size: 42, weight: .medium))
                .foregroundStyle(.gray.opacity(0.35))
        }
    }

    private var overlayContent: some View {
        HStack {
            VStack(alignment: .leading) {
                Text(item.title)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)

                Text(metadataText)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.75))
                    .lineLimit(1)

                Text(progressText)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.white.opacity(0.75))
                    .lineLimit(1)
            }

            Spacer()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .onTapGesture(perform: openDetails)
    }

    @ViewBuilder
    private var episodeSection: some View {
        if let episode = item.nextAvailableEpisode {
            VStack(spacing: 0) {
                episodeRow(episode)

                if let nextAirDate = item.nextAirDate {
                    Divider()
                        .padding(.leading, 20)

                    nextAirDateRow(nextAirDate)
                }
            }
            .background(.background)
        }
    }

    private func episodeRow(_ episode: TrackedEpisodeMetadata) -> some View {
        HStack(spacing: 12) {
            HStack {
                HStack {
                    Text(episode.episodeCode)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.secondary)

                    Text(episode.title)
                        .font(.subheadline.weight(.medium))
                }
                .lineLimit(1)

                Spacer()
            }
            .contentShape(Rectangle())
            .onTapGesture(perform: openDetails)

            HapticButton {
                markEpisodeWatched(episode)
            } label: {
                SelectionCheckmarkView(isSelected: false)
            }
            .buttonBorderShape(.circle)
            .buttonStyle(.glass)
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }

    private func nextAirDateRow(_ date: Date) -> some View {
        HStack {
            Text("Next episode \(date.formatted(date: .abbreviated, time: .omitted))")
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)

            Spacer()
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 16)
    }

    private var progressText: String {
        "\(item.watchedEpisodesCount)/\(item.airedEpisodesCount) aired watched"
    }

    private var metadataText: String {
        var components = ["Series"]

        if let year = item.firstAirDate.map({ Calendar.current.component(.year, from: $0) }) {
            components.append(String(year))
        }

        if let genre = item.genres.first?.name, !genre.isEmpty {
            components.append(genre)
        }

        return components.joined(separator: " • ")
    }

}

#Preview {
    let seriesID = TrackedMediaID.series(100)
    let episode = TrackedEpisodeMetadata(
        id: 1003,
        seriesID: seriesID,
        seasonNumber: 1,
        episodeNumber: 3,
        title: "The Golden Idol",
        airDate: .now,
        stillPath: nil,
        runtime: 45
    )

    ScrollView {
        SeriesCard(
            imageUrl: URL(string: "https://image.tmdb.org/t/p/w1280/57JocxmicOoAMhkUSmdKBlpZWMT.jpg"),
            item: SeriesHomeItem(
                id: seriesID,
                title: "Indiana Jones",
                posterPath: nil,
                backdropPath: nil,
                firstAirDate: .now,
                genres: [
                    TrackedGenreMetadata(
                        mediaID: seriesID,
                        genreID: 18,
                        name: "Drama"
                    )
                ],
                createdAt: .now,
                lastEpisodeMarkedAt: nil,
                availability: .available,
                nextAvailableEpisode: episode,
                availableEpisodesCount: 3,
                airedEpisodesCount: 5,
                watchedEpisodesCount: 2,
                nextUpcomingEpisode: nil,
                nextAirDate: .now.addingTimeInterval(60 * 60 * 24 * 7)
            )
        )
        .padding()
    }
}
