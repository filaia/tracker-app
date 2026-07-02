//
//  MovieCard.swift
//  Tracker
//
//  Created by Philip Zakharov on 17.05.2026.
//

import SwiftUI

struct MovieCard: View {
    let imageUrl: URL?
    let title: String
    let metadata: String?
    let isSelected: Bool
    let openDetails: () -> Void
    let toggleSelection: () -> Void
    
    init(imageUrl: URL?,
         title: String,
         metadata: String?,
         isSelected: Bool = false,
         openDetails: @escaping () -> Void = {},
         toggleSelection: @escaping () -> Void = {}) {
        self.imageUrl = imageUrl
        self.title = title
        self.metadata = metadata
        self.isSelected = isSelected
        self.openDetails = openDetails
        self.toggleSelection = toggleSelection
    }
    
    var body: some View {
        ZStack(alignment: .bottom) {
            RemoteImage(url: imageUrl, contentMode: .fit) {
                placeholder
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .aspectRatio(16 / 9, contentMode: .fit)
            .contentShape(RoundedRectangle(cornerRadius: Constants.cornerRadius))
            .onTapGesture(perform: openDetails)

            overlayContent
                .padding(.bottom, -8)
                .bottomGradientOverlay()
        }
        .clipShape(RoundedRectangle(cornerRadius: Constants.cornerRadius))
    }

    private var placeholder: some View {
        ZStack {
            Image(systemName: "film")
                .font(.system(size: 42, weight: .medium))
                .foregroundStyle(.gray.opacity(0.35))
        }
    }

    private var overlayContent: some View {
        HStack(alignment: .bottom) {
            HStack {
                VStack(alignment: .leading) {
                    Text(title)
                        .font(.title3.weight(.bold))
                        .foregroundStyle(.white)

                    if let metadata, !metadata.isEmpty {
                        Text(metadata)
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.white.opacity(0.75))
                    }
                }

                Spacer()
            }
            .contentShape(Rectangle())
            .onTapGesture(perform: openDetails)

            HapticButton {
                toggleSelection()
            } label: {
                SelectionCheckmarkView(isSelected: isSelected)
            }
            .buttonBorderShape(.circle)
            .buttonStyle(.glass)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview {
    ScrollView {
        VStack(spacing: 20) {
            MovieCard(
                imageUrl: URL(string: "https://image.tmdb.org/t/p/w1280/fahk0Fu7VUUfK6IkTt1R3waOD9F.jpg"),
                title: "Dune",
                metadata: "2021 • Movie",
                isSelected: true
            )

            MovieCard(
                imageUrl: URL(string: "https://image.tmdb.org/t/p/w1280/57JocxmicOoAMhkUSmdKBlpZWMT.jpg"),
                title: "Indiana Jones",
                metadata: "2022 • Movie",
                isSelected: false
            )
        }
        .padding()
    }
}
