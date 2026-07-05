//
//  EpisodeView.swift
//  Tracker
//
//  Created by Philip Zakharov on 30.05.2026.
//

import SwiftUI

struct EpisodeView: View {
    let imageURL: URL?
    let title: String
    let metadata: String?
    let overview: String?
    let isSelected: Bool
    let toggleSelection: () -> Void

    init(
        imageURL: URL?,
        title: String,
        metadata: String? = nil,
        overview: String? = nil,
        isSelected: Bool = false,
        toggleSelection: @escaping () -> Void = {}
    ) {
        self.imageURL = imageURL
        self.title = title
        self.metadata = metadata
        self.overview = overview
        self.isSelected = isSelected
        self.toggleSelection = toggleSelection
    }

    var body: some View {
        HStack(alignment: .top) {
            episodeImage

            VStack(alignment: .leading) {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.primary)

                if let metadata {
                    Text(metadata)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                if let overview {
                    Text(overview)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .padding(.top, 2)
                        .lineLimit(5)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            EpisodeSelectionCheckmarkView(isSelected: isSelected, action: toggleSelection)
        }
        .contentShape(Rectangle())
    }

    private var episodeImage: some View {
        RemoteImage(url: imageURL, contentMode: .fill) {
            ZStack {
                Color.gray.opacity(0.15)

                Image(systemName: "play.rectangle")
                    .font(.title2.weight(.medium))
                    .foregroundStyle(.gray.opacity(0.45))
            }
        }
        .frame(width: 128, height: 72)
        .clipShape(RoundedRectangle(cornerRadius: Constants.cornerRadius, style: .continuous))
    }
}

private struct EpisodeSelectionCheckmarkView: View {
    @Environment(\.colorScheme) private var colorScheme

    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        HapticButton(action: action) {
            Image(systemName: "checkmark")
                .font(.body.weight(.semibold))
                .foregroundStyle(checkmarkColor)
                .frame(width: 36, height: 36)
                .background {
                    Circle()
                        .fill(backgroundColor)
                }
                .overlay {
                    Circle()
                        .strokeBorder(borderColor, lineWidth: 1)
                }
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
    }

    private var checkmarkColor: Color {
        isSelected ? .white : .secondary
    }

    private var backgroundColor: Color {
        if isSelected {
            colorScheme == .dark ? Color.white.opacity(0.12) : Color.black.opacity(0.88)
        } else {
            Color.gray.opacity(0.12)
        }
    }

    private var borderColor: Color {
        if isSelected {
            colorScheme == .dark ? Color.white.opacity(0.18) : .clear
        } else {
            Color.gray.opacity(0.18)
        }
    }
}

#Preview(traits: .sizeThatFitsLayout) {
    VStack(spacing: 12) {
        EpisodeView(
            imageURL: URL(string: "https://image.tmdb.org/t/p/w500/rN6uN1Wwe7W9pE5m4B4fJt6i0Xo.jpg"),
            title: "Pilot",
            metadata: "S1 E1 • 58 min",
            overview: "Diagnosed with terminal cancer, Walter White starts cooking meth with a former student",
            isSelected: true
        )

        EpisodeView(
            imageURL: nil,
            title: "Episode 2",
            metadata: "S1 E2",
            overview: "The story continues.",
            isSelected: false
        )
    }
    .padding()
}
