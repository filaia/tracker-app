//
//  TMDBEndpoint.swift
//  Tracker
//
//  Created by Philip Zakharov on 18.05.2026.
//

protocol TMDBEndpoint: Endpoint {
    var appKey: String { get }
}

extension TMDBEndpoint {
    var method: HTTPMethod { .get }

    var headers: [String: String] {
        [
            "X-Tracker-App-Key": appKey,
            "Accept": "application/json"
        ]
    }
}
