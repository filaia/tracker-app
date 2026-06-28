//
//  TMDBRecommendationsResponse.swift
//  Tracker
//
//  Created by Philip Zakharov on 18.05.2026.
//

import Foundation

struct TMDBRecommendationsResponse: Decodable, Sendable {
    let page: Int
    let results: [TMDBRecommendationResultResponse]
    let totalPages: Int
    let totalResults: Int
}

struct TMDBRecommendationResultResponse: Decodable, Sendable {
    let id: Int
    let name: String?
    let originalName: String?
    let backdropPath: String?
    let title: String?
    let originalTitle: String?
    let posterPath: String?
}

extension TMDBRecommendationResultResponse: Identifiable {}

extension TMDBRecommendationsResponse {
    static let example = TMDBRecommendationsResponse(
        page: 1,
        results: [.example, .secondExample],
        totalPages: 2,
        totalResults: 40
    )
}

extension TMDBRecommendationResultResponse {
    static let example = TMDBRecommendationResultResponse(
        id: 680,
        name: nil,
        originalName: nil,
        backdropPath: "/9pkZesKMnblFfKxEhQx45YQ2kIe.jpg",
        title: "Pulp Fiction",
        originalTitle: "Pulp Fiction",
        posterPath: "/vQWk5YBFWF4bZaofAbv0tShwBvQ.jpg"
    )

    static let secondExample = TMDBRecommendationResultResponse(
        id: 13,
        name: nil,
        originalName: nil,
        backdropPath: "/arw2vcBveWOVZr6pxd9XTd1TdQa.jpg",
        title: "Forrest Gump",
        originalTitle: "Forrest Gump",
        posterPath: "/arw2vcBveWOVZr6pxd9XTd1TdQa.jpg"
    )
}
