//
//  OnboardingScreen.swift
//  Tracker
//
//  Created by Philip Zakharov on 23.06.2026.
//

import SwiftUI

struct OnboardingScreen: View {
    let onContinue: () -> Void

    var body: some View {
        ScrollView {
            VStack(spacing: 28) {
                OnboardingCollage()
                introduction
                benefits
                syncMessage
            }
            .padding(.horizontal, 24)
            .safeAreaPadding(.top, 20)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .safeAreaBar(edge: .bottom) {
            continueButton
        }
    }
}

private extension OnboardingScreen {
    var introduction: some View {
        VStack(spacing: 12) {
            Text("Always know what to watch next")
                .font(.largeTitle.weight(.bold))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)

            Text("Discover movies and series, follow upcoming releases, and track every episode in one place.")
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
    }

    var benefits: some View {
        VStack(spacing: 18) {
            OnboardingBenefitRow(
                systemImage: "sparkles",
                color: .purple,
                title: "Discover your next favorite",
                description: "Explore movies, series, people, trending titles, and genres."
            )
            OnboardingBenefitRow(
                systemImage: "calendar.badge.clock",
                color: .orange,
                title: "Never miss what’s next",
                description: "See upcoming releases and newly available episodes at a glance."
            )
            OnboardingBenefitRow(
                systemImage: "checkmark.circle.fill",
                color: .green,
                title: "Track every episode",
                description: "Keep progress organized with Watching, Paused, and Dropped."
            )
        }
    }

    var syncMessage: some View {
        Label("Your progress syncs with iCloud.", systemImage: "icloud.fill")
            .font(.footnote)
            .foregroundStyle(.secondary)
    }

    var continueButton: some View {
        Button(action: onContinue) {
            Text("Start Exploring")
                .font(.headline)
                .frame(maxWidth: .infinity)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .controlSize(.large)
        .padding(.horizontal, 24)
        .padding(.vertical, 12)
    }
}

private struct OnboardingCollage: View {
    var body: some View {
        GeometryReader { proxy in
            let cardWidth = min(proxy.size.width * 0.78, 290)

            ZStack {
                upcomingCard(width: cardWidth)
                    .rotationEffect(.degrees(-5))
                    .offset(x: -24, y: -38)

                availableCard(width: cardWidth)
                    .rotationEffect(.degrees(4))
                    .offset(x: 24, y: 34)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(height: 220)
        .accessibilityHidden(true)
    }

    private func upcomingCard(width: CGFloat) -> some View {
        mockCard(
            width: width,
            title: "A New Adventure",
            metadata: "Movie • Jun 26",
            badge: "3 days",
            systemImage: "film.fill",
            colors: [
                Color(red: 0.72, green: 0.27, blue: 0.12),
                Color(red: 0.20, green: 0.12, blue: 0.09)
            ]
        )
    }

    private func availableCard(width: CGFloat) -> some View {
        mockCard(
            width: width,
            title: "The Next Chapter",
            metadata: "S2 E4 • Available",
            badge: "Watch now",
            systemImage: "play.tv.fill",
            colors: [
                Color(red: 0.18, green: 0.43, blue: 0.30),
                Color(red: 0.07, green: 0.16, blue: 0.13)
            ]
        )
    }

    private func mockCard(width: CGFloat,
                          title: String,
                          metadata: String,
                          badge: String,
                          systemImage: String,
                          colors: [Color]) -> some View {
        HStack(spacing: 16) {
            Image(systemName: systemImage)
                .font(.title.weight(.semibold))
                .frame(width: 56, height: 72)
                .background(.white.opacity(0.16), in: RoundedRectangle(cornerRadius: 14))

            VStack(alignment: .leading, spacing: 6) {
                Text(title)
                    .font(.headline)
                    .lineLimit(1)

                Text(metadata)
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.8))

                Text(badge)
                    .font(.caption2.weight(.bold))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 5)
                    .background(.white.opacity(0.18), in: .capsule)
            }

            Spacer(minLength: 0)

            Image(systemName: "checkmark.circle.fill")
                .font(.title2)
        }
        .foregroundStyle(.white)
        .padding(16)
        .frame(width: width, height: 118)
        .background(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
        .shadow(color: colors.first?.opacity(0.3) ?? .clear, radius: 18, y: 10)
    }
}

private struct OnboardingBenefitRow: View {
    let systemImage: String
    let color: Color
    let title: String
    let description: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: systemImage)
                .font(.headline)
                .foregroundStyle(color)
                .frame(width: 40, height: 40)
                .background(color.opacity(0.14), in: RoundedRectangle(cornerRadius: 12))

            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.headline)

                Text(description)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

#Preview("Light") {
    OnboardingScreen { }
}

#Preview("Dark") {
    OnboardingScreen { }
        .preferredColorScheme(.dark)
}
