//
//  EntityHeaderView.swift
//  Tracker
//
//  Created by Philip Zakharov on 23.05.2026.
//

import SwiftUI

struct EntityHeaderView<Content: View>: View {
    let imageUrl: URL?
    
    let content: Content

    init(imageUrl: URL?, @ViewBuilder _ content: () -> Content) {
        self.imageUrl = imageUrl
        self.content = content()
    }
    
    var body: some View {
        VStack {
            Color.clear
                .overlay {
                    RemoteImage(url: imageUrl) {
                        Color.gray.opacity(0.15)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .aspectRatio(4 / 6, contentMode: .fit)
                .clipped()
                .stretchy()
                .overlay(alignment: .bottom) {
                    content
                        .frame(maxWidth: .infinity, alignment: .center)
                        .bottomGradientOverlay()
                }
        }
    }
}

#Preview {
    NavigationStack {
        ScrollView {
            EntityHeaderView(imageUrl: URL(string:
                                            "https://image.tmdb.org/t/p/w1280/fahk0Fu7VUUfK6IkTt1R3waOD9F.jpg")) {
                Text("Dune")
                    .font(.largeTitle.weight(.heavy))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
            }
        }
        .ignoresSafeArea(edges: .top)
    }
}
