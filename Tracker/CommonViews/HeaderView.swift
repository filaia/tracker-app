//
//  HeaderView.swift
//  Tracker
//
//  Created by Philip Zakharov on 17.05.2026.
//

import SwiftUI

struct HeaderView<Content: View>: View {
    let title: String
    let isChevronHidden: Bool
    let titleAction: (() -> Void)?
    @ViewBuilder var content: () -> Content

    @State private var hapticTrigger = false

    init(title: String,
         isChevronHidden: Bool = true,
         titleAction: (() -> Void)? = nil,
         @ViewBuilder content: @escaping () -> Content) {
        self.title = title
        self.isChevronHidden = isChevronHidden
        self.titleAction = titleAction
        self.content = content
    }

    init(title: String,
         isChevronHidden: Bool = false,
         titleAction: (() -> Void)? = nil) where Content == EmptyView {
        self.title = title
        self.isChevronHidden = isChevronHidden
        self.titleAction = titleAction
        self.content = { EmptyView() }
    }

    var body: some View {
        VStack(alignment: .leading) {
            if !isChevronHidden, titleAction != nil {
                Button(action: handleTitleTap) {
                    titleContent
                }
                .buttonStyle(.plain)
                .sensoryFeedback(.impact, trigger: hapticTrigger)
            } else {
                titleContent
            }
            
            content()
        }
    }

    private func handleTitleTap() {
        hapticTrigger.toggle()
        titleAction?()
    }

    private var titleContent: some View {
        HStack {
            Text(title)
                .font(.title2.bold())

            if !isChevronHidden {
                Image(systemName: "chevron.right")
                    .foregroundStyle(.gray)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}

#Preview {
    HeaderView(title: "Hello ") {
        print("tap")
    } content: {
        ForEach(1...10, id: \.self) { item in
            VStack {
                Text("Number")
                Text("\(item)")
            }
        }
    }
    .safeAreaPadding()
}
