//
//  RemoteImage.swift
//  Tracker
//
//  Created by Philip Zakharov on 21.05.2026.
//

import Kingfisher
import SwiftUI

struct RemoteImage<Placeholder: View>: View {
    let url: URL?
    let contentMode: RemoteImageContentMode
    let placeholder: () -> Placeholder

    init(
        url: URL?,
        contentMode: RemoteImageContentMode = .fill,
        @ViewBuilder placeholder: @escaping () -> Placeholder
    ) {
        self.url = url
        self.contentMode = contentMode
        self.placeholder = placeholder
    }

    var body: some View {
        Group {
            switch contentMode {
            case .fill:
                KFImage.url(url)
                    .placeholder { placeholder() }
                    .fade(duration: 0.2)
                    .cancelOnDisappear(true)
                    .resizable()
                    .scaledToFill()

            case .fit:
                KFImage.url(url)
                    .placeholder { placeholder() }
                    .fade(duration: 0.2)
                    .cancelOnDisappear(true)
                    .resizable()
                    .scaledToFit()
            }
        }
    }
}

enum RemoteImageContentMode {
    case fill
    case fit
}
