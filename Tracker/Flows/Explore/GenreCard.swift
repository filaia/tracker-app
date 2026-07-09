//
//  GenreCard.swift
//  Tracker
//
//  Created by Philip Zakharov on 18.05.2026.
//

import SwiftUI

struct GenreCategory: Identifiable {
    let id = UUID()
    let title: String
    let startColor: Color
    let endColor: Color
    let iconSystemName: String
    let movieGenreIDs: [Int]
    let tvGenreIDs: [Int]
}

struct GradientSummaryCard: View {
    let title: String
    let value: String?
    let iconSystemName: String
    let startColor: Color
    let endColor: Color
    let height: CGFloat

    init(title: String,
         value: String? = nil,
         iconSystemName: String,
         startColor: Color,
         endColor: Color,
         height: CGFloat = 125) {
        self.title = title
        self.value = value
        self.iconSystemName = iconSystemName
        self.startColor = startColor
        self.endColor = endColor
        self.height = height
    }

    var body: some View {
        RoundedRectangle(cornerRadius: Constants.cornerRadius, style: .continuous)
            .fill(
                LinearGradient(
                    colors: [startColor, endColor],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .frame(height: height)
            .overlay(alignment: .topLeading) {
                Image(systemName: iconSystemName)
                    .font(.title.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding()
            }
            .overlay(alignment: .topTrailing) {
                if let value {
                    Text(value)
                        .font(.largeTitle.weight(.bold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .padding()
                }
            }
            .overlay(alignment: .bottomLeading) {
                Text(title)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .padding()
            }
    }
}

struct GenreCategoryCard: View {
    let genre: GenreCategory
    
    var body: some View {
        GradientSummaryCard(
            title: genre.title,
            iconSystemName: genre.iconSystemName,
            startColor: genre.startColor,
            endColor: genre.endColor
        )
    }
}

struct GenreCategoryChip: View {
    let genre: GenreCategory

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: genre.iconSystemName)
                .font(.body.weight(.semibold))
                .foregroundStyle(genre.startColor)
                .frame(width: 20, height: 20)

            Text(genre.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(1)
                .minimumScaleFactor(0.82)
        }
        .padding(.horizontal, 14)
        .frame(height: 40)
        .background(
            Capsule(style: .continuous)
                .fill(Color(.secondarySystemBackground))
        )
        .overlay {
            Capsule(style: .continuous)
                .stroke(Color(.separator).opacity(0.55), lineWidth: 1)
        }
        .contentShape(Capsule(style: .continuous))
    }
}

#Preview("Genre Grid") {
    LazyVGrid(columns: [GridItem(), GridItem()]) {
        ForEach(sampleGenres) { genre in
            GenreCategoryCard(genre: genre)
        }
    }
    .padding()
}

#Preview("Genre Chips") {
    ScrollView(.horizontal) {
        LazyHGrid(rows: [GridItem(.fixed(48)), GridItem(.fixed(48))], spacing: 12) {
            ForEach(sampleGenres) { genre in
                GenreCategoryChip(genre: genre)
            }
        }
        .padding()
    }
}

#Preview("Metric") {
    GradientSummaryCard(
        title: "Watching",
        value: "0",
        iconSystemName: "play",
        startColor: .green.opacity(0.6),
        endColor: .green
    )
    .padding()
}

private let sampleGenres: [GenreCategory] = [
    GenreCategory(
        title: "Sci-Fi & Fantasy",
        startColor: .indigo,
        endColor: .blue,
        iconSystemName: "sparkles.tv",
        movieGenreIDs: [878, 14],
        tvGenreIDs: [10765]
    ),
    GenreCategory(
        title: "Crime",
        startColor: .gray,
        endColor: .black.opacity(0.75),
        iconSystemName: "lock.shield",
        movieGenreIDs: [80],
        tvGenreIDs: [80]
    ),
    GenreCategory(
        title: "Romance",
        startColor: .pink,
        endColor: .red,
        iconSystemName: "heart.fill",
        movieGenreIDs: [10749],
        tvGenreIDs: [10749]
    )
]
