//
//  TrackingButton.swift
//  Tracker
//
//  Created by Philip Zakharov on 31.05.2026.
//

import SwiftUI

struct TrackingButton: View {
    let title: String
    let imageName: String
    let isActive: Bool
    let isLoading: Bool
    let fillsWidth: Bool
    let action: () -> Void

    init(title: String,
         imageName: String,
         isActive: Bool,
         isLoading: Bool = false,
         fillsWidth: Bool = false,
         action: @escaping () -> Void) {
        self.title = title
        self.imageName = imageName
        self.isActive = isActive
        self.isLoading = isLoading
        self.fillsWidth = fillsWidth
        self.action = action
    }
    
    var body: some View {
        HapticButton(action: action) {
            ZStack {
                Label(title, systemImage: imageName)
                    .frame(maxWidth: fillsWidth ? .infinity : nil)
                    .opacity(isLoading ? 0 : 1)

                if isLoading {
                    ProgressView()
                        .controlSize(.small)
                        .tint(.white)
                }
            }
        }
        .buttonStyle(TrackingButtonStyle(color: isActive ? .green : .accentColor))
        .allowsHitTesting(!isLoading)
    }
}

private struct TrackingButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    let color: Color

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .foregroundStyle(.white.opacity(isEnabled ? 1 : 0.75))
            .background(backgroundColor, in: .capsule)
            .opacity(configuration.isPressed ? 0.8 : 1)
    }

    private var backgroundColor: Color {
        isEnabled ? color : .secondary.opacity(0.55)
    }
}

struct TrackingMenuButton<MenuItems: View>: View {
    let title: String
    let imageName: String
    let style: TrackingMenuButtonStyle
    @ViewBuilder let menuItems: () -> MenuItems

    @State private var feedbackTrigger = false

    var body: some View {
        Menu {
            menuItems()
        } label: {
            Label(title, systemImage: imageName)
        }
        .buttonBorderShape(.capsule)
        .buttonStyle(.borderedProminent)
        .tint(style.tint)
        .foregroundStyle(style.foregroundColor)
        .simultaneousGesture(TapGesture().onEnded(triggerFeedback))
        .sensoryFeedback(.selection, trigger: feedbackTrigger)
    }

    private func triggerFeedback() {
        feedbackTrigger.toggle()
    }
}

struct TrackingMenuItem: View {
    let title: String
    let imageName: String
    let role: ButtonRole?
    let action: () -> Void

    init(
        _ title: String,
        systemImage imageName: String,
        role: ButtonRole? = nil,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.imageName = imageName
        self.role = role
        self.action = action
    }

    var body: some View {
        HapticButton(role: role, action: action) {
            Label(title, systemImage: imageName)
        }
    }
}

enum TrackingMenuButtonStyle {
    case active
    case paused
    case dropped

    var tint: Color {
        switch self {
        case .active: .green
        case .paused: .yellow
        case .dropped: .red
        }
    }

    var foregroundColor: Color {
        switch self {
        case .paused: .black
        case .active, .dropped: .white
        }
    }
}

struct TrailerToolbarButton: View {
    let url: URL

    var body: some View {
        Link(destination: url) {
            Label("Trailer", systemImage: "play.rectangle.fill")
        }
        .labelStyle(.iconOnly)
        .accessibilityLabel("Trailer")
    }
}

#Preview("Tracking buttons", traits: .sizeThatFitsLayout) {
    VStack(spacing: 12) {
        TrackingButton(title: "Follow", imageName: "plus", isActive: false) { }
        TrackingButton(title: "Follow", imageName: "plus", isActive: false, isLoading: true) { }
        TrackingButton(title: "Following", imageName: "checkmark", isActive: true) { }
        TrackingButton(title: "Watch", imageName: "play.fill", isActive: false) { }
            .disabled(true)
        TrackingMenuButton(title: "Watched", imageName: "checkmark.circle.fill", style: .active) {
            TrackingMenuItem("Mark as unwatched", systemImage: "arrow.uturn.backward") { }
        }
    }
    .padding()
}
