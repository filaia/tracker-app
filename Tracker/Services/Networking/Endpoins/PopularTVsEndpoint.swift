//
//  PopularTVsEndpoint.swift
//  Tracker
//
//  Created by Philip Zakharov on 18.05.2026.
//

import Foundation

struct PopularTVsEndpoint: PagedTMDBEndpoint {
    let page: Int
    let appKey: String

    var path: String { "tv/popular" }

    var queryItems: [URLQueryItem] {
        pagedQueryItems()
    }
}
