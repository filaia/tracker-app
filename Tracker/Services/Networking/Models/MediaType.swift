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
}

extension MediaType {
    static let example: Self = .movie
}
