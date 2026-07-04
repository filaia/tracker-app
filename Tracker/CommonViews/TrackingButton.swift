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
    let visualStyle: TrackingButtonVisualStyle
    let action: () -> Void

    @ScaledMetric(relativeTo: .body) private var collapsedHeroWidth = 52
    @ScaledMetric(relativeTo: .body) private var followHeroWidth = 138
    @ScaledMetric(relativeTo: .body) private var actionHeroWidth = 190

    init(title: String,
         imageName: String,
         isActive: Bool,
         isLoading: Bool = false,
         fillsWidth: Bool = false,
         visualStyle: TrackingButtonVisualStyle = .legacy,
         action: @escaping () -> Void) {
        self.title = title
        self.imageName = imageName
        self.isActive = isActive
        self.isLoading = isLoading
        self.fillsWidth = fillsWidth
        self.visualStyle = visualStyle
        self.action = action
    }
    
    var body: some View {
        switch visualStyle {
        case .legacy:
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
            .buttonStyle(LegacyTrackingButtonStyle(color: isActive ? .green : .accentColor))
            .allowsHitTesting(!isLoading)
        case .hero(let appearance, let collapsesWhenActive, let width, let usesActiveAppearance):
            HapticButton(action: action) {
                HeroTrackingButtonLabel(
                    title: title,
                    imageName: imageName,
                    appearance: isActive && usesActiveAppearance ? .primary : appearance,
                    isLoading: isLoading,
                    isCollapsed: isActive && collapsesWhenActive,
                    width: heroWidth(collapsesWhenActive: collapsesWhenActive, width: width),
                    fillsAvailableWidth: width == .fillsAvailable
                )
            }
            .buttonStyle(HeroTrackingButtonStyle())
            .allowsHitTesting(!isLoading)
            .animation(.spring(response: 0.36, dampingFraction: 0.78), value: isActive)
            .animation(.spring(response: 0.36, dampingFraction: 0.78), value: isLoading)
        }
    }

    private func heroWidth(collapsesWhenActive: Bool, width: TrackingHeroButtonWidth) -> CGFloat? {
        if isActive && collapsesWhenActive {
            return collapsedHeroWidth
        }

        if collapsesWhenActive {
            return followHeroWidth
        }

        switch width {
        case .intrinsic:
            return nil
        case .fixedAction:
            return actionHeroWidth
        case .fillsAvailable:
            return nil
        }
    }
}

extension TrackingButton {
    init(
        title: String,
        isActive: Bool,
        isLoading: Bool = false,
        fillsWidth: Bool = false,
        visualStyle: TrackingButtonVisualStyle = .legacy,
        action: @escaping () -> Void
    ) {
        self.init(
            title: title,
            imageName: "",
            isActive: isActive,
            isLoading: isLoading,
            fillsWidth: fillsWidth,
            visualStyle: visualStyle,
            action: action
        )
    }
}

enum TrackingButtonVisualStyle {
    case legacy
    case hero(
        appearance: TrackingActionAppearance = .secondary,
        collapsesWhenActive: Bool = false,
        width: TrackingHeroButtonWidth = .intrinsic,
        usesActiveAppearance: Bool = true
    )
}

enum TrackingHeroButtonWidth {
    case intrinsic
    case fixedAction
    case fillsAvailable
}

enum TrackingActionAppearance: Equatable {
    case primary
    case secondary
    case warning
    case destructive

    var background: Color {
        switch self {
        case .primary:
            .white.opacity(0.94)
        case .secondary:
            Color(red: 0.08, green: 0.08, blue: 0.09).opacity(0.88)
        case .warning:
            Color(red: 0.10, green: 0.10, blue: 0.11).opacity(0.90)
        case .destructive:
            Color(red: 0.18, green: 0.05, blue: 0.05).opacity(0.90)
        }
    }

    var foreground: Color {
        switch self {
        case .primary:
            .black
        case .secondary, .warning:
            .white.opacity(0.92)
        case .destructive:
            Color(red: 1.0, green: 0.72, blue: 0.68)
        }
    }

    var progressTint: Color {
        switch self {
        case .primary:
            .black
        case .secondary, .warning:
            .white
        case .destructive:
            Color(red: 1.0, green: 0.72, blue: 0.68)
        }
    }

}

private struct LegacyTrackingButtonStyle: ButtonStyle {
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

private struct HeroTrackingButtonLabel: View {
    let title: String
    let imageName: String
    let appearance: TrackingActionAppearance
    let isLoading: Bool
    let isCollapsed: Bool
    let width: CGFloat?
    let fillsAvailableWidth: Bool
    var showsChevron = false

    @ScaledMetric(relativeTo: .body) private var horizontalPadding = 18
    @ScaledMetric(relativeTo: .body) private var regularMinWidth = 124
    @ScaledMetric(relativeTo: .body) private var collapsedMinWidth = 52
    @ScaledMetric(relativeTo: .body) private var minHeight = 54
    @ScaledMetric(relativeTo: .body) private var regularCornerRadius = 17
    @ScaledMetric(relativeTo: .body) private var collapsedCornerRadius = 26

    var body: some View {
        ZStack {
            if isCollapsed {
                Image(systemName: "checkmark")
                    .font(.body.weight(.bold))
                    .transition(.scale(scale: 0.72).combined(with: .opacity))
            } else {
                HStack(spacing: 8) {
                    if !imageName.isEmpty {
                        Image(systemName: imageName)
                            .font(.body.weight(.bold))
                    }

                    Text(title)
                        .lineLimit(1)

                    if showsChevron {
                        Image(systemName: "chevron.down")
                            .font(.caption.weight(.bold))
                    }
                }
                .transition(.move(edge: .leading).combined(with: .opacity))
            }
        }
        .opacity(isLoading ? 0 : 1)
        .overlay {
            if isLoading {
                ProgressView()
                    .controlSize(.small)
                    .tint(appearance.progressTint)
            }
        }
        .font(.body.weight(.semibold))
        .foregroundStyle(appearance.foreground)
        .padding(.horizontal, isCollapsed ? 0 : horizontalPadding)
        .frame(width: width)
        .frame(maxWidth: fillsAvailableWidth ? .infinity : nil)
        .frame(minWidth: isCollapsed ? collapsedMinWidth : regularMinWidth, minHeight: minHeight)
        .background(appearance.background)
        .clipShape(RoundedRectangle(cornerRadius: isCollapsed ? collapsedCornerRadius : regularCornerRadius, style: .continuous))
        .contentShape(RoundedRectangle(cornerRadius: isCollapsed ? collapsedCornerRadius : regularCornerRadius, style: .continuous))
    }
}

private struct HeroTrackingButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .saturation(isEnabled ? 1 : 0.25)
            .opacity(heroOpacity(isPressed: configuration.isPressed))
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
    }

    private func heroOpacity(isPressed: Bool) -> Double {
        if !isEnabled {
            return 0.58
        }

        return isPressed ? 0.84 : 1
    }
}

struct TrackingMenuButton<MenuItems: View>: View {
    let title: String
    let imageName: String
    let style: TrackingMenuButtonStyle
    @ViewBuilder let menuItems: () -> MenuItems

    @State private var feedbackTrigger = false
    @ScaledMetric(relativeTo: .body) private var menuWidth = 190

    var body: some View {
        Menu {
            menuItems()
        } label: {
            HeroTrackingButtonLabel(
                title: title,
                imageName: imageName,
                appearance: style.appearance,
                isLoading: false,
                isCollapsed: false,
                width: menuWidth,
                fillsAvailableWidth: false,
                showsChevron: true
            )
        }
        .buttonStyle(.plain)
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

    var appearance: TrackingActionAppearance {
        switch self {
        case .active:
            .primary
        case .paused:
            .secondary
        case .dropped:
            .destructive
        }
    }
}

struct TrackingActionsRow<Content: View>: View {
    @ViewBuilder let content: () -> Content

    @ScaledMetric(relativeTo: .body) private var maxWidth = 360

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                content()
            }

            VStack(spacing: 12) {
                content()
            }
        }
        .frame(maxWidth: maxWidth)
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
        TrackingButton(
            title: "Follow",
            imageName: "plus",
            isActive: false,
            visualStyle: .hero(collapsesWhenActive: true)
        ) { }
        TrackingButton(
            title: "Following",
            imageName: "checkmark",
            isActive: true,
            visualStyle: .hero(collapsesWhenActive: true)
        ) { }
        TrackingMenuButton(title: "Watched", imageName: "checkmark.circle.fill", style: .active) {
            TrackingMenuItem("Mark as unwatched", systemImage: "arrow.uturn.backward") { }
        }
    }
    .padding()
}
