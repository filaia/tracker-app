//
//  TMDBSearchResponse.swift
//  Tracker
//
//  Created by Philip Zakharov on 18.05.2026.
//

import Foundation

nonisolated struct TMDBSearchResponse: Decodable, Sendable {
    let page: Int
    let results: [TMDBSearchResultResponse]
    let totalPages: Int
    let totalResults: Int
}

nonisolated struct TMDBSearchResultResponse: Decodable, Sendable {
    let id: Int
    let adult: Bool?
    let name: String?
    let originalName: String?
    let mediaType: MediaType
    let popularity: Double?
    let gender: Int?
    let knownForDepartment: String?
    let profilePath: String?
    let knownFor: [TMDBKnownForResponse]?
    let backdropPath: String?
    let title: String?
    let originalTitle: String?
    let overview: String?
    let posterPath: String?
    let genreIds: [Int]?
    let releaseDate: String?
    let video: Bool?
    let voteAverage: Double?
    let voteCount: Int?
    let firstAirDate: String?
    let originCountry: [String]?
}

struct TMDBKnownForResponse: Decodable, Sendable {
    let id: Int
    let adult: Bool?
    let backdropPath: String?
    let title: String?
    let originalTitle: String?
    let overview: String?
    let posterPath: String?
    let mediaType: MediaType?
    let genreIds: [Int]?
    let popularity: Double?
    let releaseDate: String?
    let video: Bool?
    let voteAverage: Double?
    let voteCount: Int?
}

extension TMDBSearchResponse {
    static let example = TMDBSearchResponse(
        page: 1,
        results: [.movieExample, .tvExample, .personExample],
        totalPages: 1,
        totalResults: 3
    )
}

extension TMDBSearchResultResponse {
    static let example = movieExample

    static let movieExample = TMDBSearchResultResponse(
        id: 343611,
        adult: false,
        name: nil,
        originalName: nil,
        mediaType: .movie,
        popularity: 26.818468,
        gender: nil,
        knownForDepartment: nil,
        profilePath: nil,
        knownFor: nil,
        backdropPath: "/4ynQYtSEuU5hyipcGkfD6ncwtwz.jpg",
        title: "Jack Reacher: Never Go Back",
        originalTitle: "Jack Reacher: Never Go Back",
        overview: "Jack Reacher must uncover the truth behind a major government conspiracy in order to clear his name.",
        posterPath: "/IfB9hy4JH1eH6HEfIgIGORXi5h.jpg",
        genreIds: [53, 28, 80, 18, 9648],
        releaseDate: "2016-10-19",
        video: false,
        voteAverage: 4.19,
        voteCount: 201,
        firstAirDate: nil,
        originCountry: nil
    )

    static let tvExample = TMDBSearchResultResponse(
        id: 1399,
        adult: false,
        name: "Game of Thrones",
        originalName: "Game of Thrones",
        mediaType: .tv,
        popularity: 369.4,
        gender: nil,
        knownForDepartment: nil,
        profilePath: nil,
        knownFor: nil,
        backdropPath: "/suopoADq0k8YZr4dQXcU6pToj6s.jpg",
        title: nil,
        originalTitle: nil,
        overview: "Seven noble families fight for control of the mythical land of Westeros.",
        posterPath: "/1XS1oqL89opfnbLl8WnZY1O1uJx.jpg",
        genreIds: [10765, 18, 10759],
        releaseDate: nil,
        video: nil,
        voteAverage: 8.5,
        voteCount: 24000,
        firstAirDate: "2011-04-17",
        originCountry: ["US"]
    )

    static let personExample = TMDBSearchResultResponse(
        id: 287,
        adult: false,
        name: "Brad Pitt",
        originalName: "Brad Pitt",
        mediaType: .person,
        popularity: 36.7,
        gender: 2,
        knownForDepartment: "Acting",
        profilePath: "/ajNaPmXVVMJFg9GWmu6MJzTaXdV.jpg",
        knownFor: [.example, .secondExample],
        backdropPath: nil,
        title: nil,
        originalTitle: nil,
        overview: nil,
        posterPath: nil,
        genreIds: nil,
        releaseDate: nil,
        video: nil,
        voteAverage: nil,
        voteCount: nil,
        firstAirDate: nil,
        originCountry: nil
    )
}

extension TMDBKnownForResponse {
    static let example = TMDBKnownForResponse(
        id: 550,
        adult: false,
        backdropPath: "/52AfXWuXCHn3UjD17rBruA9f5qb.jpg",
        title: "Fight Club",
        originalTitle: "Fight Club",
        overview: "An insomniac office worker crosses paths with a soap salesman who changes his life.",
        posterPath: "/pB8BM7pdSp6B6Ih7QZ4DrQ3PmJK.jpg",
        mediaType: .movie,
        genreIds: [18],
        popularity: 68.3,
        releaseDate: "1999-10-15",
        video: false,
        voteAverage: 8.4,
        voteCount: 29000
    )

    static let secondExample = TMDBKnownForResponse(
        id: 807,
        adult: false,
        backdropPath: "/suaEOtk1N1sgg2MTM7oZd2cfVp3.jpg",
        title: "Se7en",
        originalTitle: "Se7en",
        overview: "Two detectives hunt a serial killer who uses the seven deadly sins as his motives.",
        posterPath: "/6yoghtyTpznpBik8EngEmJskVUO.jpg",
        mediaType: .movie,
        genreIds: [80, 9648, 53],
        popularity: 55.9,
        releaseDate: "1995-09-22",
        video: false,
        voteAverage: 8.37,
        voteCount: 21000
    )
}
