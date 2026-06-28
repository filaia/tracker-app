//
//  TrendingAllEndpoint.swift
//  Tracker
//
//  Created by Philip Zakharov on 18.05.2026.
//

import Foundation

enum TrendingWindow: String, Sendable {
    case day
    case week
}

struct TrendingAllEndpoint: TMDBEndpoint {
    let window: TrendingWindow
    let page: Int
    let appKey: String

    var path: String { "trending/all/\(window.rawValue)" }

    var queryItems: [URLQueryItem] {
        [URLQueryItem(name: "page", value: String(page))]
    }
}
