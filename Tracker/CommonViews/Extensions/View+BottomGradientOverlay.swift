//
//  View+BottomGradientOverlay.swift
//  Tracker
//
//  Created by Philip Zakharov on 17.05.2026.
//

import SwiftUI

extension View {
    func bottomGradientOverlay() -> some View {
        self
            .safeAreaPadding(.horizontal)
            .padding(.vertical, 24)
            .background(
                LinearGradient(
                    colors: [
                        .black.opacity(0.7),
                        .black.opacity(0.3),
                        .clear
                    ],
                    startPoint: .bottom,
                    endPoint: .top
                )
            )
    }
}

#Preview {
    ZStack(alignment: .bottomLeading) {
        Color.orange

        VStack(alignment: .leading, spacing: 6) {
            Text("Dune")
                .font(.title.weight(.bold))
                .foregroundStyle(.white)

            Text("2023 • Movie")
                .foregroundStyle(.white.opacity(0.8))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .bottomGradientOverlay()
    }
    .aspectRatio(16 / 10, contentMode: .fit)
}
