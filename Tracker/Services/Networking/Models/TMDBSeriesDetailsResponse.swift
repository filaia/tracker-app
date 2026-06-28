//
//  TMDBSeriesDetailsResponse.swift
//  Tracker
//
//  Created by Philip Zakharov on 18.05.2026.
//

import Foundation

nonisolated struct TMDBSeriesDetailsResponse: Decodable, Sendable {
    let id: Int
    let adult: Bool?
    let backdropPath: String?
    let createdBy: [TMDBCreatedByResponse]?
    let episodeRunTime: [Int]?
    let firstAirDate: String?
    let genres: [TMDBGenreResponse]?
    let homepage: String?
    let inProduction: Bool?
    let languages: [String]?
    let lastAirDate: String?
    let lastEpisodeToAir: TMDBLastEpisodeToAirResponse?
    let name: String?
    let nextEpisodeToAir: TMDBLastEpisodeToAirResponse?
    let networks: [TMDBNetworkResponse]?
    let numberOfEpisodes, numberOfSeasons: Int?
    let originCountry: [String]?
    let originalLanguage: String?
    let originalName: String?
    let overview: String?
    let popularity: Double?
    let posterPath: String?
    let productionCompanies: [TMDBNetworkResponse]?
    let productionCountries: [TMDBProductionCountryResponse]?
    let seasons: [TMDBSeasonResponse]?
    let spokenLanguages: [TMDBSpokenLanguageResponse]?
    let status: String?
    let tagline: String?
    let type: String?
    let voteAverage: Double?
    let voteCount: Int?
    let credits: TMDBCreditsResponse?
    let recommendations: TMDBRecommendationsResponse?
    let videos: TMDBVideosResponse?
}

nonisolated struct TMDBLastEpisodeToAirResponse: Decodable, Sendable {
    let id: Int
    let name: String?
    let overview: String?
    let voteAverage: Double?
    let voteCount: Int?
    let airDate: String?
    let episodeNumber: Int?
    let productionCode: String?
    let runtime: Int?
    let seasonNumber: Int?
    let showId: Int?
    let stillPath: String?
}

nonisolated struct TMDBSeasonResponse: Decodable, Sendable {
    let id: Int
    let airDate: String?
    let episodeCount: Int?
    let name: String?
    let overview: String?
    let posterPath: String?
    let seasonNumber: Int?
    let voteAverage: Double?
}

nonisolated struct TMDBSeriesSeasonsDetailsResponse: Decodable, Sendable {
    let id: Int
    let _id: String?
    let airDate: String?
    let episodes: [TMDBEpisodeResponse]?
    let name: String?
    let networks: [TMDBNetworkResponse]?
    let overview: String?
    let posterPath: String?
    let seasonNumber: Int?
    let voteAverage: Double?
}

nonisolated struct TMDBEpisodeResponse: Decodable, Sendable {
    let id: Int
    let airDate: String?
    let episodeNumber: Int?
    let episodeType: String?
    let name: String?
    let overview: String?
    let productionCode: String?
    let runtime: Int?
    let seasonNumber: Int?
    let showId: Int?
    let stillPath: String?
    let voteAverage: Double?
    let voteCount: Int?
    let crew: [TMDBCrewResponse]?
    let guestStars: [TMDBCrewResponse]?
}

nonisolated struct TMDBCrewResponse: Decodable, Sendable {
    let id: Int
    let department: String?
    let job: String?
    let creditId: String?
    let adult: Bool?
    let gender: Int?
    let knownForDepartment: String?
    let name: String?
    let originalName: String?
    let popularity: Double?
    let profilePath: String?
    let character: String?
    let order: Int?
}

nonisolated struct TMDBCreatedByResponse: Decodable, Sendable {
    let id: Int
    let creditId, name: String?
    let gender: Int?
    let profilePath: String?
}

nonisolated struct TMDBNetworkResponse: Decodable, Sendable {
    let id: Int
    let logoPath: String?
    let name: String
    let originCountry: String
}

extension TMDBSeriesDetailsResponse {
    static let example = TMDBSeriesDetailsResponse(
        id: 1396,
        adult: false,
        backdropPath: "/tsRy63Mu5cu8etL1X7ZLyf7UP1M.jpg",
        createdBy: [.example],
        episodeRunTime: [47],
        firstAirDate: "2008-01-20",
        genres: [.example, .actionExample],
        homepage: "http://www.amc.com/shows/breaking-bad",
        inProduction: false,
        languages: ["en"],
        lastAirDate: "2013-09-29",
        lastEpisodeToAir: .example,
        name: "Breaking Bad",
        nextEpisodeToAir: nil,
        networks: [.example],
        numberOfEpisodes: 62,
        numberOfSeasons: 5,
        originCountry: ["US"],
        originalLanguage: "en",
        originalName: "Breaking Bad",
        overview: "A high school chemistry teacher turned methamphetamine producer navigates the dangers of the criminal world.",
        popularity: 220.3,
        posterPath: "/ztkUQFLlC19CCMYHW9o1zWhJRNq.jpg",
        productionCompanies: [.sonyExample],
        productionCountries: [.example],
        seasons: [.example, .finalSeasonExample],
        spokenLanguages: [.example],
        status: "Ended",
        tagline: "Remember my name",
        type: "Scripted",
        voteAverage: 8.9,
        voteCount: 15000,
        credits: .example,
        recommendations: .example,
        videos: .example
    )
}

extension TMDBLastEpisodeToAirResponse {
    static let example = TMDBLastEpisodeToAirResponse(
        id: 62161,
        name: "Felina",
        overview: "Walter White ties up loose ends and returns to Albuquerque for a final reckoning.",
        voteAverage: 9.9,
        voteCount: 140,
        airDate: "2013-09-29",
        episodeNumber: 16,
        productionCode: "516",
        runtime: 55,
        seasonNumber: 5,
        showId: 1396,
        stillPath: "/pA0YwyhvdDXQp0HOg5LZ8w0M6SP.jpg"
    )
}

extension TMDBSeasonResponse {
    static let example = TMDBSeasonResponse(
        id: 3572,
        airDate: "2008-01-20",
        episodeCount: 7,
        name: "Season 1",
        overview: "Walter White begins his transformation.",
        posterPath: "/1BP4xYv9ZG4ZVHkL3n4B4Zf4v7U.jpg",
        seasonNumber: 1,
        voteAverage: 8.3
    )

    static let finalSeasonExample = TMDBSeasonResponse(
        id: 3578,
        airDate: "2012-07-15",
        episodeCount: 16,
        name: "Season 5",
        overview: "Walt’s empire peaks before everything collapses.",
        posterPath: "/mFnF8tpPMqEwti2J2aMhYGZYdv0.jpg",
        seasonNumber: 5,
        voteAverage: 9.1
    )
}

extension TMDBSeriesSeasonsDetailsResponse {
    static let example = TMDBSeriesSeasonsDetailsResponse(
        id: 3572,
        _id: "52542282760ee313280017f9",
        airDate: "2008-01-20",
        episodes: [.example],
        name: "Season 1",
        networks: [.example],
        overview: "Walter White takes his first steps into the drug trade.",
        posterPath: "/1BP4xYv9ZG4ZVHkL3n4B4Zf4v7U.jpg",
        seasonNumber: 1,
        voteAverage: 8.3
    )
}

extension TMDBEpisodeResponse {
    static let example = TMDBEpisodeResponse(
        id: 62085,
        airDate: "2008-01-20",
        episodeNumber: 1,
        episodeType: "standard",
        name: "Pilot",
        overview: "Diagnosed with terminal cancer, Walter White starts cooking meth with a former student.",
        productionCode: "101",
        runtime: 58,
        seasonNumber: 1,
        showId: 1396,
        stillPath: "/rN6uN1Wwe7W9pE5m4B4fJt6i0Xo.jpg",
        voteAverage: 8.4,
        voteCount: 180,
        crew: [.example],
        guestStars: [.guestStarExample]
    )
}

extension TMDBCrewResponse {
    static let example = TMDBCrewResponse(
        id: 66633,
        department: "Directing",
        job: "Director",
        creditId: "52542287760ee31328001fb1",
        adult: false,
        gender: 2,
        knownForDepartment: "Directing",
        name: "Vince Gilligan",
        originalName: "Vince Gilligan",
        popularity: 11.6,
        profilePath: "/uFh3OrB3kbl5n0v4w8Q0M4G1B0S.jpg",
        character: nil,
        order: nil
    )

    static let guestStarExample = TMDBCrewResponse(
        id: 17419,
        department: "Acting",
        job: nil,
        creditId: "52542287760ee31328001fb7",
        adult: false,
        gender: 2,
        knownForDepartment: "Acting",
        name: "Raymond Cruz",
        originalName: "Raymond Cruz",
        popularity: 8.1,
        profilePath: "/c8S7MCA9n4LFlKxN0nZ7m8m6p4p.jpg",
        character: "Tuco Salamanca",
        order: 12
    )
}

extension TMDBCreatedByResponse {
    static let example = TMDBCreatedByResponse(
        id: 66633,
        creditId: "52542282760ee313280017f5",
        name: "Vince Gilligan",
        gender: 2,
        profilePath: "/uFh3OrB3kbl5n0v4w8Q0M4G1B0S.jpg"
    )
}

extension TMDBNetworkResponse {
    static let example = TMDBNetworkResponse(
        id: 174,
        logoPath: "/alqLicR1ZMHMaZGP3xRQxn9sq7p.png",
        name: "AMC",
        originCountry: "US"
    )

    static let sonyExample = TMDBNetworkResponse(
        id: 5,
        logoPath: "/71BqEFAF4V3qjjMPCpLuyJFB9A.png",
        name: "Sony Pictures Television",
        originCountry: "US"
    )
}
