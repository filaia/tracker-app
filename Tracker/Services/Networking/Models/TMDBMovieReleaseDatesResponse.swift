//
//  TMDBMovieReleaseDatesResponse.swift
//  Tracker
//
//  Created by Philip Zakharov on 07.07.2026.
//

import Foundation

nonisolated struct TMDBMovieReleaseDatesResponse: Decodable, Sendable {
    let id: Int
    let results: [TMDBMovieReleaseDatesCountryResponse]
}

nonisolated struct TMDBMovieReleaseDatesCountryResponse: Decodable, Sendable {
    let iso31661: String
    let releaseDates: [TMDBMovieReleaseDateResponse]
}

nonisolated struct TMDBMovieReleaseDateResponse: Decodable, Sendable {
    let releaseDate: String
    let type: Int
}

extension TMDBMovieReleaseDatesResponse {
    static let example = TMDBMovieReleaseDatesResponse(
        id: TMDBMovieDetailsResponse.example.id,
        results: [
            TMDBMovieReleaseDatesCountryResponse(
                iso31661: "US",
                releaseDates: [
                    TMDBMovieReleaseDateResponse(
                        releaseDate: "1999-10-15T00:00:00.000Z",
                        type: 3
                    ),
                    TMDBMovieReleaseDateResponse(
                        releaseDate: "2000-06-06T00:00:00.000Z",
                        type: 4
                    )
                ]
            )
        ]
    )
}
