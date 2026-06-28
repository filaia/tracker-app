//
//  PopularMoviesEndpoint.swift
//  Tracker
//
//  Created by Philip Zakharov on 18.05.2026.
//

import Foundation

struct PopularMoviesEndpoint: PagedTMDBEndpoint {
    let page: Int
    let appKey: String

    var path: String { "movie/popular" }

    var queryItems: [URLQueryItem] {
        pagedQueryItems()
    }
}
