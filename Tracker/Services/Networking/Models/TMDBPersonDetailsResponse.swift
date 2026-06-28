//
//  TMDBPersonDetailsResponse.swift
//  Tracker
//
//  Created by Philip Zakharov on 18.05.2026.
//

import Foundation

nonisolated struct TMDBPersonDetailsResponse: Decodable, Sendable {
    let id: Int
    let adult: Bool?
    let alsoKnownAs: [String]?
    let biography: String?
    let birthday: String?
    let gender: Int?
    let imdbId: String?
    let knownForDepartment: String?
    let name: String?
    let placeOfBirth: String?
    let popularity: Double?
    let profilePath: String?
    let combinedCredits: TMDBPersonCombinedCreditsResponse?
}

extension TMDBPersonDetailsResponse {
    static let example = TMDBPersonDetailsResponse(
        id: 6384,
        adult: false,
        alsoKnownAs: ["Keanu Charles Reeves", "키아누 리브스"],
        biography: "Keanu Reeves is a Canadian actor known for The Matrix, Speed, and the John Wick series.",
        birthday: "1964-09-02",
        gender: 2,
        imdbId: "nm0000206",
        knownForDepartment: "Acting",
        name: "Keanu Reeves",
        placeOfBirth: "Beirut, Lebanon",
        popularity: 58.9,
        profilePath: "/8RZLOyYGsoRe9p44q8K0vfQ1g0L.jpg",
        combinedCredits: .example
    )
}
