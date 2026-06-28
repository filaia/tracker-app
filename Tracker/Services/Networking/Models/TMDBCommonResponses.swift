//
//  TMDBGenreResponse.swift
//  Tracker
//
//  Created by Philip Zakharov on 18.05.2026.
//

import Foundation

struct TMDBGenreResponse: Decodable, Sendable {
    let id: Int
    let name: String
}

struct TMDBProductionCountryResponse: Decodable, Sendable {
    let iso31661: String?
    let name: String?
}

struct TMDBSpokenLanguageResponse: Decodable, Sendable {
    let englishName: String?
    let iso6391: String?
    let name: String?
}

struct TMDBCreditsResponse: Decodable, Sendable {
    let cast: [TMDBCastResponse]?
    let crew: [TMDBCastResponse]?
}

struct TMDBCastResponse: Decodable, Sendable {
    let id: Int
    let adult: Bool?
    let gender: Int?
    let knownForDepartment: String?
    let name: String?
    let originalName: String?
    let popularity: Double?
    let profilePath: String?
    let castId: Int?
    let character: String?
    let creditId: String?
    let order: Int?
    let department: String?
    let job: String?
}

extension TMDBCastResponse: Identifiable {}

extension TMDBGenreResponse {
    static let example = TMDBGenreResponse(id: 18, name: "Drama")
    static let actionExample = TMDBGenreResponse(id: 28, name: "Action")
    static let scienceFictionExample = TMDBGenreResponse(id: 878, name: "Science Fiction")
}

extension TMDBProductionCountryResponse {
    static let example = TMDBProductionCountryResponse(
        iso31661: "US",
        name: "United States of America"
    )
}

extension TMDBSpokenLanguageResponse {
    static let example = TMDBSpokenLanguageResponse(
        englishName: "English",
        iso6391: "en",
        name: "English"
    )
    static let koreanExample = TMDBSpokenLanguageResponse(
        englishName: "Korean",
        iso6391: "ko",
        name: "한국어/조선말"
    )
}

extension TMDBCreditsResponse {
    static let example = TMDBCreditsResponse(
        cast: [.example, .supportingExample],
        crew: [.directorExample]
    )
}

extension TMDBCastResponse {
    static let example = TMDBCastResponse(
        id: 287,
        adult: false,
        gender: 2,
        knownForDepartment: "Acting",
        name: "Brad Pitt",
        originalName: "Brad Pitt",
        popularity: 36.7,
        profilePath: "/ajNaPmXVVMJFg9GWmu6MJzTaXdV.jpg",
        castId: 4,
        character: "Tyler Durden",
        creditId: "52fe4250c3a36847f80149f3",
        order: 1,
        department: nil,
        job: nil
    )

    static let supportingExample = TMDBCastResponse(
        id: 819,
        adult: false,
        gender: 2,
        knownForDepartment: "Acting",
        name: "Edward Norton",
        originalName: "Edward Norton",
        popularity: 24.1,
        profilePath: "/5XBzD5WuTyVQZeS4VI25z2moMeY.jpg",
        castId: 3,
        character: "The Narrator",
        creditId: "52fe4250c3a36847f80149ef",
        order: 0,
        department: nil,
        job: nil
    )

    static let directorExample = TMDBCastResponse(
        id: 7467,
        adult: false,
        gender: 2,
        knownForDepartment: "Directing",
        name: "David Fincher",
        originalName: "David Fincher",
        popularity: 20.4,
        profilePath: "/tpEczFclQZeKAiCsSkOLt8eBfag.jpg",
        castId: nil,
        character: nil,
        creditId: "52fe4250c3a36847f80149e5",
        order: nil,
        department: "Directing",
        job: "Director"
    )
}
