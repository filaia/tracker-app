//
//  TMDBTrendingAllResponse.swift
//  Tracker
//
//  Created by Philip Zakharov on 18.05.2026.
//

import Foundation

nonisolated struct TMDBTrendingAllResponse: Decodable, Sendable {
    let page: Int
    let results: [TMDBTrendingResultResponse]
    let totalPages: Int
    let totalResults: Int
}

nonisolated struct TMDBTrendingResultResponse: Decodable, Sendable {
    let id: Int
    let adult: Bool?
    let backdropPath: String?
    let title: String?
    let originalLanguage: String?
    let originalTitle: String?
    let overview: String?
    let posterPath: String?
    let mediaType: MediaType
    let genreIds: [Int]?
    let popularity: Double?
    let releaseDate: String?
    let video: Bool?
    let voteAverage: Double?
    let voteCount: Int?
    let name: String?
    let originalName: String?
    let firstAirDate: String?
    let originCountry: [String]?
}

extension TMDBTrendingAllResponse {
    static let example = TMDBTrendingAllResponse(
        page: 1,
        results: [.movieExample, .tvExample],
        totalPages: 1000,
        totalResults: 20000
    )
}

extension TMDBTrendingResultResponse {
    static let movieExample = TMDBTrendingResultResponse(
        id: 934433,
        adult: false,
        backdropPath: "/44immBwzhDVyjn87b3x3l9mlhAD.jpg",
        title: "Scream VI",
        originalLanguage: "en",
        originalTitle: "Scream VI",
        overview: "Following the latest Ghostface killings, the four survivors leave Woodsboro behind and start a fresh chapter.",
        posterPath: "/wDWwtvkRRlgTiUr6TyLSMX8FCuZ.jpg",
        mediaType: .movie,
        genreIds: [27, 9648, 53],
        popularity: 609.941,
        releaseDate: "2023-03-08",
        video: false,
        voteAverage: 7.374,
        voteCount: 684,
        name: nil,
        originalName: nil,
        firstAirDate: nil,
        originCountry: nil
    )
    
    static let tvExample = TMDBTrendingResultResponse(
        id: 103768,
        adult: false,
        backdropPath: "/8P15FsYcTwQZ4G5rRMd1TKD14Aq.jpg",
        title: nil,
        originalLanguage: "en",
        originalTitle: nil,
        overview: "On a perilous adventure across a post-apocalyptic world, a lovable boy who's half-human and half-deer searches for a new beginning with a gruff protector.",
        posterPath: "/dBxxtfhC4vYrxB2fLsSxOTY2dQc.jpg",
        mediaType: .tv,
        genreIds: [18, 10765],
        popularity: 137.498,
        releaseDate: nil,
        video: nil,
        voteAverage: 7.928,
        voteCount: 1094,
        name: "Sweet Tooth",
        originalName: "Sweet Tooth",
        firstAirDate: "2021-06-04",
        originCountry: ["US"]
    )
}
