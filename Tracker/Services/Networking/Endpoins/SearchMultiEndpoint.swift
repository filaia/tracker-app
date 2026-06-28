//
//  SearchMultiEndpoint.swift
//  Tracker
//
//  Created by Philip Zakharov on 18.05.2026.
//

import Foundation

struct SearchMultiEndpoint: PagedTMDBEndpoint {
    let query: String
    let page: Int
    let appKey: String

    var path: String { "search/multi" }

    var queryItems: [URLQueryItem] {
        pagedQueryItems(extra: [URLQueryItem(name: "query", value: query)])
    }
}
