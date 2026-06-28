//
//  TMDBDiscoveryResponse.swift
//  Tracker
//
//  Created by Filipp Zakharov on 18.05.2026.
//

import Foundation

nonisolated struct TMDBDiscoveryResponse: Decodable, Sendable {
    let page: Int
    let results: [TMDBDiscoveryResultResponse]
    let totalPages: Int
    let totalResults: Int
}

nonisolated struct TMDBDiscoveryResultResponse: Decodable, Sendable {
    let id: Int
    let mediaType: MediaType?
    let name: String?
    let originalName: String?
    let profilePath: String?
    let backdropPath: String?
    let title: String?
    let originalTitle: String?
    let posterPath: String?
}

extension TMDBDiscoveryResponse {
    static let example = TMDBDiscoveryResponse(
        page: 1,
        results: [
            .movieExample,
            .tvExample,
            .personExample
        ],
        totalPages: 10,
        totalResults: 200
    )
}

extension TMDBDiscoveryResultResponse {
    static let example = movieExample

    static let movieExample = TMDBDiscoveryResultResponse(
        id: 693134,
        mediaType: .movie,
        name: nil,
        originalName: nil,
        profilePath: nil,
        backdropPath: "/xOMo8BRK7PfcJv9JCnx7s5hj0PX.jpg",
        title: "Dune: Part Two",
        originalTitle: "Dune: Part Two",
        posterPath: "/1pdfLvkbY9ohJlCjQH2CZjjYVvJ.jpg"
    )

    static let tvExample = TMDBDiscoveryResultResponse(
        id: 100088,
        mediaType: .tv,
        name: "The Last of Us",
        originalName: "The Last of Us",
        profilePath: nil,
        backdropPath: "/uKvVjHNqB5VmOrdxqAt2F7J78ED.jpg",
        title: nil,
        originalTitle: nil,
        posterPath: "/dmo6TYuuJgaYinXBPjrgG9mB5od.jpg"
    )

    static let personExample = TMDBDiscoveryResultResponse(
        id: 505710,
        mediaType: .person,
        name: "Zendaya",
        originalName: "Zendaya",
        profilePath: "/3WdOloHpjtjL7D9Loaqp0RelLJ7.jpg",
        backdropPath: nil,
        title: nil,
        originalTitle: nil,
        posterPath: nil
    )
}
