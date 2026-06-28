//
//  TMDBPersonCombinedCreditsResponse.swift
//  Tracker
//
//  Created by Philip Zakharov on 18.05.2026.
//

import Foundation

struct TMDBPersonCombinedCreditsResponse: Decodable, Sendable {
    let cast: [TMDBPersonCombinedCreditResponse]?
    let crew: [TMDBPersonCombinedCreditResponse]?
}

struct TMDBPersonCombinedCreditResponse: Decodable, Sendable {
    enum Role {
        case cast
        case crew
    }

    let id: Int
    let mediaType: MediaType?
    let name: String?
    let originalName: String?
    let title: String?
    let originalTitle: String?
    let posterPath: String?
    let backdropPath: String?
    let character: String?
    let job: String?
    let department: String?
    let popularity: Double?

    private func imageURL(path: String?) -> URL? {
        guard let path else { return nil }
        return URL(string: "https://image.tmdb.org/t/p/w500\(path)")
    }
}

extension TMDBPersonCombinedCreditResponse: Identifiable {}

extension TMDBPersonCombinedCreditsResponse {
    static let example = TMDBPersonCombinedCreditsResponse(
        cast: [.example, .johnWickExample, .tvExample],
        crew: nil
    )
}

extension TMDBPersonCombinedCreditResponse {
    static let example = TMDBPersonCombinedCreditResponse(
        id: 603,
        mediaType: .movie,
        name: nil,
        originalName: nil,
        title: "The Matrix",
        originalTitle: "The Matrix",
        posterPath: "/f89U3ADr1oiB1s9GkdPOEpXUk5H.jpg",
        backdropPath: "/icmmSD4vTTDKOq2vvdulafOGw93.jpg",
        character: "Neo",
        job: nil,
        department: nil,
        popularity: 78.4
    )

    static let johnWickExample = TMDBPersonCombinedCreditResponse(
        id: 245891,
        mediaType: .movie,
        name: nil,
        originalName: nil,
        title: "John Wick",
        originalTitle: "John Wick",
        posterPath: "/fZPSd91yGE9fCcCe6OoQr6E3Bev.jpg",
        backdropPath: "/umC04Cozevu8nn3JTDJ1pc7PVTn.jpg",
        character: "John Wick",
        job: nil,
        department: nil,
        popularity: 61.2
    )

    static let tvExample = TMDBPersonCombinedCreditResponse(
        id: 66732,
        mediaType: .tv,
        name: "Swedish Dicks",
        originalName: "Swedish Dicks",
        title: nil,
        originalTitle: nil,
        posterPath: "/kxtwV0A5QvL3xR271GGBqBPdZiZ.jpg",
        backdropPath: "/9mrc42NoCj6x5V2Lx1oYQWGWp9J.jpg",
        character: "Tex",
        job: nil,
        department: nil,
        popularity: 10.8
    )
}
