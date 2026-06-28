//
//  GenreCategory+Presets.swift
//  Tracker
//
//  Created by Philip Zakharov on 25.05.2026.
//

import SwiftUI

extension GenreCategory {
    static let exploreGenres: [GenreCategory] = [
        GenreCategory(
            title: "Action & Adventure",
            startColor: .orange,
            endColor: .red,
            iconSystemName: "map.fill",
            movieGenreIDs: [28, 12],
            tvGenreIDs: [10759, 10768]
        ),
        GenreCategory(
            title: "Drama",
            startColor: .indigo,
            endColor: .purple,
            iconSystemName: "theatermasks.circle.fill",
            movieGenreIDs: [18],
            tvGenreIDs: [18]
        ),
        GenreCategory(
            title: "Comedy",
            startColor: .yellow,
            endColor: .orange,
            iconSystemName: "face.smiling.fill",
            movieGenreIDs: [35],
            tvGenreIDs: [35]
        ),
        GenreCategory(
            title: "Thriller",
            startColor: .gray,
            endColor: .black.opacity(0.8),
            iconSystemName: "magnifyingglass.circle.fill",
            movieGenreIDs: [53],
            tvGenreIDs: [9648, 80]
        ),
        GenreCategory(
            title: "Crime",
            startColor: .mint,
            endColor: .teal,
            iconSystemName: "dot.scope",
            movieGenreIDs: [80],
            tvGenreIDs: [80]
        ),
        GenreCategory(
            title: "Sci-Fi & Fantasy",
            startColor: .blue,
            endColor: .indigo,
            iconSystemName: "atom",
            movieGenreIDs: [878, 14],
            tvGenreIDs: [10765]
        ),
        GenreCategory(
            title: "Horror",
            startColor: .red,
            endColor: .brown,
            iconSystemName: "face.dashed.fill",
            movieGenreIDs: [27],
            tvGenreIDs: [9648]
        ),
        GenreCategory(
            title: "Romance",
            startColor: .pink,
            endColor: .red,
            iconSystemName: "heart.fill",
            movieGenreIDs: [10749],
            tvGenreIDs: [10749]
        ),
        GenreCategory(
            title: "Mystery",
            startColor: .purple,
            endColor: .indigo,
            iconSystemName: "questionmark.circle.fill",
            movieGenreIDs: [9648],
            tvGenreIDs: [9648]
        ),
        GenreCategory(
            title: "Documentary",
            startColor: .green,
            endColor: .mint,
            iconSystemName: "video.fill",
            movieGenreIDs: [99],
            tvGenreIDs: [99]
        )
    ]
}
