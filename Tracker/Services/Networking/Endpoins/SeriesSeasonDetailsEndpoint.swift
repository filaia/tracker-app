//
//  SeriesSeasonDetailsEndpoint.swift
//  Tracker
//
//  Created by Philip Zakharov on 30.05.2026.
//

import Foundation

struct SeriesSeasonDetailsEndpoint: TMDBEndpoint {
    let seriesId: Int
    let seasonNumber: Int
    let appKey: String

    var path: String { "tv/\(seriesId)/season/\(seasonNumber)" }

    var queryItems: [URLQueryItem] { [] }
}
