//
//  DiscoverMoviesEndpoint.swift
//  Tracker
//
//  Created by Philip Zakharov on 21.05.2026.
//

import Foundation

struct DiscoverMoviesEndpoint: PagedTMDBEndpoint {
    let genreIDs: [Int]
    let page: Int
    let appKey: String

    var path: String { "discover/movie" }

    var queryItems: [URLQueryItem] {
        pagedQueryItems(
            extra: [
                URLQueryItem(name: "with_genres", value: genreIDs.map(String.init).joined(separator: ","))
            ]
        )
    }
}
