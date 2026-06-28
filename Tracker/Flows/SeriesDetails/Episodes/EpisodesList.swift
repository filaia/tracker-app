//
//  EpisodesList.swift
//  Tracker
//
//  Created by Philip Zakharov on 30.05.2026.
//

import Foundation

struct EpisodesList {
    let title: String
    let overview: String?
    let episodes: [SeriesEpisode]
}

struct SeriesEpisode: Identifiable {
    let id: Int
    let seasonNumber: Int
    let episodeNumber: Int
    let title: String
    let airDate: Date?
    let metadata: String?
    let overview: String?
    let imageURL: URL?

    init(response: TMDBEpisodeResponse, imageURLBuilder: TMDBImageURLBuilder) {
        id = response.id
        seasonNumber = response.seasonNumber ?? 0
        episodeNumber = response.episodeNumber ?? 0
        title = response.name ?? "Episode \(response.episodeNumber ?? 0)"
        airDate = TMDBDateParser().date(from: response.airDate)
        overview = response.overview.nonEmptyValue
        imageURL = imageURLBuilder.url(path: response.stillPath, width: .poster)

        var parts: [String] = []
        if let seasonNumber = response.seasonNumber, let episodeNumber = response.episodeNumber {
            parts.append("S\(seasonNumber) E\(episodeNumber)")
        }
        if let runtime = response.runtime, runtime > 0 {
            parts.append("\(runtime) min")
        }

        metadata = parts.isEmpty ? nil : parts.joined(separator: " • ")
    }
}

struct EpisodesListMapper {
    let imageURLBuilder: TMDBImageURLBuilder

    init(imageURLBuilder: TMDBImageURLBuilder = TMDBImageURLBuilder()) {
        self.imageURLBuilder = imageURLBuilder
    }

    func map(_ response: TMDBSeriesSeasonsDetailsResponse) -> EpisodesList {
        EpisodesList(
            title: response.name ?? "Season \(response.seasonNumber ?? 0)",
            overview: response.overview.nonEmptyValue,
            episodes: response.episodes?.map {
                SeriesEpisode(response: $0, imageURLBuilder: imageURLBuilder)
            } ?? []
        )
    }
}
