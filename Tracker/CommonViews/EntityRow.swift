//
//  EntityRow.swift
//  Tracker
//
//  Created by Philip Zakharov on 18.05.2026.
//

import SwiftUI

struct EntityRow: View {
    let url: URL?
    let title: String
        
    var body: some View {
        Color.clear
            .overlay {
                ZStack {
                    placeholder
                    
                    if let url {
                        RemoteImage(url: url) {
                            EmptyView()
                        }
                    }
                }
            }
        .aspectRatio(2 / 3, contentMode: .fit)
        .frame(maxWidth: .infinity)
        .contentShape(RoundedRectangle(cornerRadius: Constants.cornerRadius, style: .continuous))
        .clipShape(RoundedRectangle(cornerRadius: Constants.cornerRadius, style: .continuous))
    }
    
    private var placeholder: some View {
        GeometryReader { proxy in
            ZStack {
                Color.gray.opacity(0.15)
                
                Text(title)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .lineLimit(3)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(width: max(proxy.size.width - 24, 0))
                    .padding(12)
            }
            .frame(width: proxy.size.width, height: proxy.size.height)
        }
    }
}

#Preview {
    ScrollView {
        LazyVGrid(columns: [GridItem(.flexible()),
                            GridItem(.flexible()),
                            GridItem(.flexible())]) {
            EntityRow(url: URL(string: "https://image.tmdb.org/t/p/w1280/1pdfLvkbY9ohJlCjQH2CZjjYVvJ.jpg"), title: "Dune")
            EntityRow(url: nil, title: "Inception")
            EntityRow(url: URL(string: "https://invalid-url.com/image.jpg"), title: "Broken URL")
            EntityRow(url: nil, title: "")
            EntityRow(url: URL(string: "https://image.tmdb.org/t/p/w1280/qNBAXBIQlnOThrVvA6mA2B5ggV6.jpg"), title: "Interstellar")
            EntityRow(url: URL(string: "https://image.tmdb.org/t/p/w1280/8UlWHLMpgZm9bx6QYh0NFoq67TZ.jpg"), title: "Batman")
        }
        .padding()
    }
}
