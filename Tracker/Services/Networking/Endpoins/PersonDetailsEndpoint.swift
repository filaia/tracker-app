//
//  PersonDetailsEndpoint.swift
//  Tracker
//
//  Created by Philip Zakharov on 24.05.2026.
//

import Foundation

struct PersonDetailsEndpoint: TMDBEndpoint {
    let id: Int
    let appKey: String

    var path: String { "person/\(id)" }

    var queryItems: [URLQueryItem] { [] }
}
