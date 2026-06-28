//
//  MovieDetailsEndpoint.swift
//  Tracker
//
//  Created by Philip Zakharov on 23.05.2026.
//

import Foundation

struct MovieDetailsEndpoint: TMDBEndpoint {
    let id: Int
    let appKey: String
    
    var path: String { "movie/\(id)" }
    
    var queryItems: [URLQueryItem] { [] }
}
