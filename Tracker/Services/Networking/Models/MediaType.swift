//
//  MediaType.swift
//  Tracker
//
//  Created by Philip Zakharov on 18.05.2026.
//

import Foundation

enum MediaType: String, Decodable, Sendable {
    case movie
    case person
    case tv
    // Preserve search results when TMDB returns media types the app cannot open yet.
    case unknown

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let rawValue = try container.decode(String.self)
        self = MediaType(rawValue: rawValue) ?? .unknown
    }
}

extension MediaType {
    static let example: Self = .movie
}
