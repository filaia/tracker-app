//
//  DiscoverMoviesEndpoint.swift
//  Tracker
//
//  Created by Philip Zakharov on 21.05.2026.
//

import Foundation

struct DiscoverMoviesEndpoint: PagedTMDBEndpoint {
    let genreIDs: [Int]
    let watchProviderID: Int?
    let watchRegion: String
    let page: Int
    let appKey: String

    var path: String { "discover/movie" }

    var queryItems: [URLQueryItem] {
        var extra: [URLQueryItem] = []

        if genreIDs.isEmpty == false {
            extra.append(URLQueryItem(name: "with_genres", value: genreIDs.map(String.init).joined(separator: ",")))
        }

        if let watchProviderID {
            extra.append(URLQueryItem(name: "with_watch_providers", value: String(watchProviderID)))
            extra.append(URLQueryItem(name: "watch_region", value: watchRegion))
            extra.append(URLQueryItem(name: "with_watch_monetization_types", value: "flatrate"))
        }

        return pagedQueryItems(extra: extra)
    }
}
