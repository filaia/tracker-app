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
        poster
            .clipShape(RoundedRectangle(cornerRadius: Constants.cornerRadius))
    }

    private var poster: some View {
        ZStack(alignment: .bottom) {
            RemoteImage(url: imageUrl, contentMode: .fit) {
                placeholder
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .aspectRatio(16 / 9, contentMode: .fit)

            overlayContent
                .padding(.bottom, -8)
                .bottomGradientOverlay()
        }
        .overlay(alignment: .topLeading) {
            if item.remainingSeasonsCount > 0 {
                SeasonPill("\(item.remainingSeasonsCount) more seasons", icon: "rectangle.stack.fill")
                    .padding(16)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture(perform: openDetails)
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
        HStack(alignment: .bottom, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(1)

                Text(seasonProgressText)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.78))
                    .lineLimit(1)
            }

            Spacer(minLength: 6)

            if let episode = item.nextAvailableEpisode {
                HapticButton {
                    markEpisodeWatched(episode)
                } label: {
                    SelectionCheckmarkView(isSelected: false)
                }
                .buttonBorderShape(.circle)
                .buttonStyle(.glass)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var seasonProgressText: String {
        let season = item.currentSeasonNumber ?? item.nextAvailableEpisode?.seasonNumber ?? 1
        return "Season \(season) · \(item.remainingEpisodesInCurrentSeason) episodes left"
    }

}

private struct SeasonPill: View {
    let text: String
    let icon: String

    init(_ text: String, icon: String) {
        self.text = text
        self.icon = icon
    }

    var body: some View {
        Label(text, systemImage: icon)
            .font(.caption.weight(.bold))
            .foregroundStyle(.white)
            .lineLimit(1)
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(.black.opacity(0.44), in: Capsule())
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
                currentSeasonNumber: 1,
                remainingEpisodesInCurrentSeason: 3,
                remainingSeasonsCount: 2,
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
