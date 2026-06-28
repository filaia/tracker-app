//
//  TMDBVideoResponse.swift
//  Tracker
//
//  Created by Philip Zakharov on 18.05.2026.
//

import Foundation

struct TMDBVideosResponse: Decodable, Sendable {
    let results: [TMDBVideoResponse]
}

struct TMDBVideoResponse: Decodable, Sendable {
    let name: String?
    let key: String
    let site: String
    let type: String
    let official: Bool
    let publishedAt: String?
}

extension TMDBVideosResponse {
    static let example = TMDBVideosResponse(results: [.example, .teaserExample])

    var preferredTrailerURL: URL? {
        let youtubeVideos = results.filter(\.isYouTubeVideo)
        let video = youtubeVideos.first(where: \.isOfficialTrailer)
            ?? youtubeVideos.max { $0.publicationSortKey < $1.publicationSortKey }
        return video?.youtubeURL
    }
}

private extension TMDBVideoResponse {
    var isYouTubeVideo: Bool {
        site.caseInsensitiveCompare("YouTube") == .orderedSame
    }

    var isOfficialTrailer: Bool {
        official && type.caseInsensitiveCompare("Trailer") == .orderedSame
    }

    var publicationSortKey: String {
        publishedAt ?? ""
    }

    var youtubeURL: URL? {
        var components = URLComponents(string: "https://www.youtube.com/watch")
        components?.queryItems = [URLQueryItem(name: "v", value: key)]
        return components?.url
    }
}

extension TMDBVideoResponse {
    static let example = TMDBVideoResponse(
        name: "Official Trailer",
        key: "BdJKm16Co6M",
        site: "YouTube",
        type: "Trailer",
        official: true,
        publishedAt: "2024-01-26T15:00:03.000Z"
    )

    static let teaserExample = TMDBVideoResponse(
        name: "Official Teaser",
        key: "dQw4w9WgXcQ",
        site: "YouTube",
        type: "Teaser",
        official: true,
        publishedAt: "2023-12-12T14:00:00.000Z"
    )
}
