//
//  UpcomingCard.swift
//  Tracker
//
//  Created by Philip Zakharov on 17.05.2026.
//

import SwiftUI

struct UpcomingCard: View {
    let imageUrl: URL?
    let title: String
    let metadata: String?
    let badge: String?
    let openDetails: () -> Void

    init(imageUrl: URL?,
         title: String,
         metadata: String?,
         badge: String? = nil,
         openDetails: @escaping () -> Void = {}) {
        self.imageUrl = imageUrl
        self.title = title
        self.metadata = metadata
        self.badge = badge
        self.openDetails = openDetails
    }

    var body: some View {
        RemoteImage(url: imageUrl) {
            placeholder
        }
        .frame(width: 280, height: 180)
        .overlay(alignment: .topLeading) {
            if let badge, !badge.isEmpty {
                Text(badge)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(.black.opacity(0.4))
                    .clipShape(Capsule())
                    .padding(12)
            }
        }
        .overlay(alignment: .bottomLeading) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.white)

                if let metadata, !metadata.isEmpty {
                    Text(metadata)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.white.opacity(0.8))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding()
            .background(
                LinearGradient(
                    colors: [.clear, .black.opacity(0.75)],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        }
        .clipShape(RoundedRectangle(cornerRadius: Constants.cornerRadius))
        .contentShape(RoundedRectangle(cornerRadius: Constants.cornerRadius))
        .onTapGesture(perform: openDetails)
    }

    private var placeholder: some View {
        ZStack {
            LinearGradient(
                colors: [.orange.opacity(0.35), .pink.opacity(0.2)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Image(systemName: "sparkles.tv")
                .font(.system(size: 40, weight: .medium))
                .foregroundStyle(.white.opacity(0.75))
        }
    }
}

struct MediaListCard: View {
    let imageURL: URL?
    let title: String
    let metadata: String
    let badge: String?
    let placeholderSystemImage: String
    let openDetails: () -> Void

    var body: some View {
        ZStack(alignment: .bottom) {
            RemoteImage(url: imageURL, contentMode: .fit) {
                placeholder
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .aspectRatio(16 / 9, contentMode: .fit)

            overlayContent
                .padding(.bottom, -8)
                .bottomGradientOverlay()
        }
        .clipShape(RoundedRectangle(cornerRadius: Constants.cornerRadius))
        .contentShape(RoundedRectangle(cornerRadius: Constants.cornerRadius))
        .onTapGesture(perform: openDetails)
        .accessibilityAddTraits(.isButton)
    }

    private var placeholder: some View {
        ZStack {
            LinearGradient(
                colors: [.orange.opacity(0.35), .pink.opacity(0.2)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Image(systemName: placeholderSystemImage)
                .font(.system(size: 42, weight: .medium))
                .foregroundStyle(.white.opacity(0.75))
        }
    }

    private var overlayContent: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let badge {
                Text(badge)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(.black.opacity(0.4))
                    .clipShape(Capsule())
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.white)

                Text(metadata)
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(.white.opacity(0.8))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview {
    ScrollView(.horizontal) {
        LazyHStack {
            UpcomingCard(
                imageUrl: URL(string: "https://image.tmdb.org/t/p/w1280/fahk0Fu7VUUfK6IkTt1R3waOD9F.jpg"),
                title: "Dune: Part Two",
                metadata: "Tonight • 21:00",
                badge: "Up Next"
            )

            UpcomingCard(
                imageUrl: URL(string: "https://image.tmdb.org/t/p/w1280/57JocxmicOoAMhkUSmdKBlpZWMT.jpg"),
                title: "Indiana Jones",
                metadata: "Tomorrow • Adventure",
                badge: "Premiere"
            )
        }
        .padding()
    }
}
