//
//  View+Stretchy.swift
//  Tracker
//
//  Created by Philip Zakharov on 23.05.2026.
//

import SwiftUI

extension View {
    func stretchy() -> some View {
        visualEffect { effect, geometry in
            let currentHeight = geometry.size.height
            let scrollOffset = geometry.frame(in: .scrollView).minY
            let positiveOffset = max(0, scrollOffset)
            
            let newHeight = currentHeight + positiveOffset
            let scaleFactor = newHeight / currentHeight
            
            return effect.scaleEffect(x: scaleFactor, y: scaleFactor,
                                      anchor: .bottom)
        }
    }
}

#Preview {
    ScrollView {
        VStack {
            LinearGradient(
                colors: [.indigo, .cyan, .mint],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .frame(height: 280)
            .stretchy()
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 8) {
                    Text("Stretchy Header")
                        .font(.largeTitle.weight(.bold))
                }
                .foregroundStyle(.white)
                .safeAreaPadding()
            }
        }
    }
    .ignoresSafeArea(edges: .top)

}
