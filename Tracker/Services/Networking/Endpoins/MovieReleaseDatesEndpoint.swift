//
//  MovieReleaseDatesEndpoint.swift
//  Tracker
//
//  Created by Philip Zakharov on 07.07.2026.
//

import Foundation

struct MovieReleaseDatesEndpoint: TMDBEndpoint {
    let id: Int
    let appKey: String

    var path: String { "movie/\(id)/release_dates" }

    var queryItems: [URLQueryItem] { [] }
}
