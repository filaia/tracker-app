//
//  PagedTMDBEndpoint.swift
//  Tracker
//
//  Created by Philip Zakharov on 18.05.2026.
//

import Foundation

protocol PagedTMDBEndpoint: TMDBEndpoint {
    var page: Int { get }
}

extension PagedTMDBEndpoint {
    func pagedQueryItems(extra: [URLQueryItem] = []) -> [URLQueryItem] {
        extra + [
            URLQueryItem(name: "page", value: String(page))
        ]
    }
}
