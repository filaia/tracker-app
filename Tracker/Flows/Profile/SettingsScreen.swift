//
//  SettingsScreen.swift
//  Tracker
//
//  Created by Philip Zakharov on 01.06.2026.
//

import SQLiteData
import SwiftUI
import UIKit

struct SettingsScreen: View {
    @Environment(\.openURL) private var openURL
    @Environment(CloudSyncCoordinator.self) private var cloudSyncCoordinator
    @Environment(SyncEngine.self) private var syncEngine
    @Environment(SQLiteTrackingRepository.self) private var tracking
    @AppStorage(MovieAvailabilityPreference.storageKey) private var movieAvailabilityPreference = MovieAvailabilityPreference.theatrical.rawValue
    @State private var presentedAlert: SettingsAlert?

    var body: some View {
        Form {
            Section("Notifications") {
                NotificationComingSoonRow()
            }

            Section {
                Picker("Movie Availability", selection: $movieAvailabilityPreference) {
                    ForEach(MovieAvailabilityPreference.allCases) { preference in
                        Text(preference.title)
                            .tag(preference.rawValue)
                    }
                }
            } header: {
                Text("Availability")
            } footer: {
                Text("Digital release dates use your device region.")
            }

            Section {
                LabeledContent {
                    Text(cloudSyncCoordinator.cloudSyncStatus.title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(cloudSyncCoordinator.cloudSyncStatus.color)
                } label: {
                    Label("iCloud Sync", systemImage: "icloud.fill")
                }

                Button {
                    syncNow()
                } label: {
                    SettingsRowContent(title: "Sync Now", systemImage: "arrow.triangle.2.circlepath") {
                        SyncNowStatusView(
                            isSyncing: cloudSyncCoordinator.isSyncing || syncEngine.isFetchingChanges,
                            lastSyncTitle: lastSyncTitle
                        )
                    }
                }
                .buttonStyle(.plain)
                .disabled(cloudSyncCoordinator.isSyncing || syncEngine.isFetchingChanges)
            } header: {
                Text("iCloud")
            } footer: {
                CloudSyncFooter(
                    statusMessage: cloudSyncCoordinator.cloudSyncStatus.message,
                    errorMessage: cloudSyncCoordinator.syncErrorMessage
                )
            }

            Section("Support") {
                Button {
                    sendFeedback()
                } label: {
                    SettingsRowContent(title: "Send Feedback", systemImage: "envelope") {
                        Image(systemName: "chevron.forward")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    }
                }
                .buttonStyle(.plain)
            }

            Section("About") {
                LabeledContent("Version", value: AppVersion.current)

                SettingsLinkRow(
                    title: "Privacy Policy",
                    systemImage: "hand.raised",
                    url: SettingsURL.privacy,
                    openURL: openURL
                )
            }

            Section("Data") {
                Button(role: .destructive) {
                    presentedAlert = .deleteAllDataConfirmation
                } label: {
                    Text("Delete All Data")
                }
            }
        }
        .navigationTitle("Settings")
        .toolbarTitleDisplayMode(.inlineLarge)
        .tint(.blue)
        .task {
            await cloudSyncCoordinator.loadCloudSyncStatus()
        }
        .alert(item: $presentedAlert) { alert in
            switch alert {
            case .deleteAllDataConfirmation:
                Alert(
                    title: Text("Delete all data?"),
                    message: Text("This will remove all followed movies, series, watched progress, profile stats, and synced iCloud tracking data."),
                    primaryButton: .destructive(Text("Delete")) {
                        tracking.deleteAllData()
                    },
                    secondaryButton: .cancel()
                )
            case .feedbackEmailUnavailable:
                Alert(
                    title: Text("Couldn’t Open Email"),
                    message: Text("No email app is available. You can copy the feedback address instead."),
                    primaryButton: .default(Text("Copy Email")) {
                        UIPasteboard.general.string = FeedbackEmail.recipient
                    },
                    secondaryButton: .cancel()
                )
            }
        }
    }

    private var lastSyncTitle: String {
        LastSyncFormatter.string(timestamp: cloudSyncCoordinator.lastCloudSyncAt)
    }

    private func sendFeedback() {
        guard let url = FeedbackEmail.makeURL() else {
            presentedAlert = .feedbackEmailUnavailable
            return
        }

        openURL(url) { isAccepted in
            if !isAccepted {
                presentedAlert = .feedbackEmailUnavailable
            }
        }
    }

    private func syncNow() {
        Task {
            await cloudSyncCoordinator.syncNow()
        }
    }
}

private struct NotificationComingSoonRow: View {
    var body: some View {
        LabeledContent {
            Text("Coming Soon")
                .font(.caption2.weight(.bold))
                .foregroundStyle(.blue)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(Color.blue.tertiary, in: Capsule())
                .overlay {
                    Capsule()
                        .strokeBorder(Color.blue.secondary)
                }
        } label: {
            Label {
                VStack(alignment: .leading) {
                    Text("Notifications")

                    Text("Release and episode reminders")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } icon: {
                Image(systemName: "bell.badge.fill")
            }
        }
    }
}

private struct SettingsLinkRow: View {
    let title: String
    let systemImage: String
    let url: URL?
    let openURL: OpenURLAction

    var body: some View {
        Button {
            guard let url else {
                return
            }

            openURL(url)
        } label: {
            SettingsRowContent(title: title, systemImage: systemImage) {
                Image(systemName: "chevron.forward")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
        }
        .buttonStyle(.plain)
    }
}

private struct SettingsRowContent<TrailingContent: View>: View {
    let title: String
    let systemImage: String
    @ViewBuilder let trailingContent: () -> TrailingContent

    var body: some View {
        LabeledContent {
            trailingContent()
        } label: {
            Label(title, systemImage: systemImage)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}

private struct SyncNowStatusView: View {
    let isSyncing: Bool
    let lastSyncTitle: String

    var body: some View {
        if isSyncing {
            ProgressView()
                .controlSize(.small)
        } else {
            Text(lastSyncTitle)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

private struct CloudSyncFooter: View {
    let statusMessage: String?
    let errorMessage: String?

    var body: some View {
        if let message = errorMessage ?? statusMessage {
            Text(message)
        }
    }
}

private extension CloudSyncStatus {
    var color: Color {
        switch self {
        case .on:
            .green
        case .loading, .unknown:
            .secondary
        case .unavailable, .temporarilyUnavailable, .restricted:
            .orange
        }
    }
}

private enum SettingsURL {
    static let privacy = URL(string: "https://gist.github.com/filaia/737dc1c2b0b7f9dd0015cedb7a68e64e")
}

private enum LastSyncFormatter {
    static func string(timestamp: Double) -> String {
        guard timestamp > 0 else {
            return "Never synced"
        }

        let date = Date(timeIntervalSince1970: timestamp)
        if Calendar.current.isDateInToday(date) {
            return "Last: \(date.formatted(date: .omitted, time: .shortened))"
        }

        return "Last: \(date.formatted(.dateTime.month(.abbreviated).day().hour().minute()))"
    }
}

private enum AppVersion {
    static var current: String {
        let version = Bundle.main.settingsInfoDictionaryValue(forKey: "CFBundleShortVersionString")
        let build = Bundle.main.settingsInfoDictionaryValue(forKey: "CFBundleVersion")
        return "\(version) (\(build))"
    }
}

private extension Bundle {
    func settingsInfoDictionaryValue(forKey key: String) -> String {
        object(forInfoDictionaryKey: key) as? String ?? "Unknown"
    }
}

private enum SettingsAlert: Identifiable {
    case deleteAllDataConfirmation
    case feedbackEmailUnavailable

    var id: Self { self }
}

#Preview {
    let database = TrackingDatabase.previewDatabase()
    let tracking = SQLiteTrackingRepository(database: database)
    let syncEngine = try! SQLiteData.SyncEngine(
        for: database,
        tables: TrackedMediaRecordRow.self
    )

    NavigationStack {
        SettingsScreen()
    }
    .environment(tracking)
    .environment(syncEngine)
    .environment(CloudSyncCoordinator(syncEngine: syncEngine, tracking: tracking))
}
