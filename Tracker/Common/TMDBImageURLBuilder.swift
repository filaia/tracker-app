//
//  TMDBImageURLBuilder.swift
//  Tracker
//
//  Created by Philip Zakharov on 30.05.2026.
//

import Foundation

struct TMDBImageURLBuilder {
    enum Width: String {
        case poster = "w500"
        case backdrop = "w1280"
    }

    func url(path: String?, width: Width) -> URL? {
        guard let path else { return nil }
        return URL(string: "https://image.tmdb.org/t/p/\(width.rawValue)\(path)")
    }
}
