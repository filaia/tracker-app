//
//  SeriesDetailsEndpoint.swift
//  Tracker
//
//  Created by Philip Zakharov on 30.05.2026.
//

import Foundation

struct SeriesDetailsEndpoint: TMDBEndpoint {
    let id: Int
    let appKey: String

    var path: String { "tv/\(id)" }

    var queryItems: [URLQueryItem] { [] }
}
