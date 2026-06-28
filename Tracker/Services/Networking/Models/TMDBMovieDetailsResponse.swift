//
//  TMDBMovieDetailsResponse.swift
//  Tracker
//
//  Created by Philip Zakharov on 18.05.2026.
//

import Foundation

nonisolated struct TMDBMovieDetailsResponse: Decodable, Sendable {
    let id: Int
    let adult: Bool?
    let backdropPath: String?
    let budget: Int?
    let genres: [TMDBGenreResponse]?
    let homepage: String?
    let imdbId: String?
    let originCountry: [String]?
    let originalLanguage: String?
    let originalTitle: String?
    let overview: String?
    let popularity: Double?
    let posterPath: String?
    let productionCompanies: [TMDBProductionCompanyResponse]?
    let productionCountries: [TMDBProductionCountryResponse]?
    let releaseDate: String?
    let revenue: Int?
    let runtime: Int?
    let spokenLanguages: [TMDBSpokenLanguageResponse]?
    let status: String?
    let tagline: String?
    let title: String?
    let video: Bool?
    let voteAverage: Double?
    let voteCount: Int?
    let credits: TMDBCreditsResponse?
    let recommendations: TMDBRecommendationsResponse?
    let videos: TMDBVideosResponse?
}

struct TMDBProductionCompanyResponse: Decodable, Sendable {
    let id: Int
    let logoPath: String?
    let name: String
    let originCountry: String
}

extension TMDBMovieDetailsResponse {
    static let example = TMDBMovieDetailsResponse(
        id: 550,
        adult: false,
        backdropPath: "/52AfXWuXCHn3UjD17rBruA9f5qb.jpg",
        budget: 63000000,
        genres: [.example, .actionExample],
        homepage: "http://www.foxmovies.com/movies/fight-club",
        imdbId: "tt0137523",
        originCountry: ["US"],
        originalLanguage: "en",
        originalTitle: "Fight Club",
        overview: "A ticking-time-bomb insomniac and a slippery soap salesman channel primal aggression into an underground fight club.",
        popularity: 68.3,
        posterPath: "/pB8BM7pdSp6B6Ih7QZ4DrQ3PmJK.jpg",
        productionCompanies: [.example, .regencyExample],
        productionCountries: [.example],
        releaseDate: "1999-10-15",
        revenue: 100853753,
        runtime: 139,
        spokenLanguages: [.example],
        status: "Released",
        tagline: "Mischief. Mayhem. Soap.",
        title: "Fight Club",
        video: false,
        voteAverage: 8.4,
        voteCount: 29000,
        credits: .example,
        recommendations: .example,
        videos: .example
    )
}

extension TMDBProductionCompanyResponse {
    static let example = TMDBProductionCompanyResponse(
        id: 711,
        logoPath: "/tEiIH5QesdheJmDAqQwvtN60727.png",
        name: "Fox 2000 Pictures",
        originCountry: "US"
    )

    static let regencyExample = TMDBProductionCompanyResponse(
        id: 508,
        logoPath: "/7PzJdsLGlR7oW4J0J5Q4aI4jLhb.png",
        name: "Regency Enterprises",
        originCountry: "US"
    )
}
