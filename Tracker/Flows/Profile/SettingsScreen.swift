//
//  SettingsScreen.swift
//  Tracker
//
//  Created by Philip Zakharov on 01.06.2026.
//

import CloudKit
import SQLiteData
import SwiftUI
import UIKit

struct SettingsScreen: View {
    @Environment(\.openURL) private var openURL
    @Environment(SyncEngine.self) private var syncEngine
    @Environment(SQLiteTrackingRepository.self) private var tracking
    @AppStorage(SettingsStorage.lastCloudSyncAtKey) private var lastCloudSyncAt = 0.0
    @State private var presentedAlert: SettingsAlert?
    @State private var cloudSyncStatus = CloudSyncStatus.loading
    @State private var syncErrorMessage: String?
    @State private var isSyncing = false

    var body: some View {
        Form {
            Section("Notifications") {
                NotificationComingSoonRow()
            }

            Section {
                LabeledContent {
                    Text(cloudSyncStatus.title)
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(cloudSyncStatus.color)
                } label: {
                    Label("iCloud Sync", systemImage: "icloud.fill")
                }

                Button {
                    syncNow()
                } label: {
                    LabeledContent {
                        SyncNowStatusView(
                            isSyncing: isSyncing || syncEngine.isFetchingChanges,
                            lastSyncTitle: lastSyncTitle
                        )
                    } label: {
                        Label("Sync Now", systemImage: "arrow.triangle.2.circlepath")
                    }
                }
                .buttonStyle(.plain)
                .disabled(isSyncing || syncEngine.isFetchingChanges)
            } header: {
                Text("iCloud")
            } footer: {
                CloudSyncFooter(
                    statusMessage: cloudSyncStatus.message,
                    errorMessage: syncErrorMessage
                )
            }

            Section("Support") {
                Button {
                    sendFeedback()
                } label: {
                    LabeledContent {
                        Image(systemName: "chevron.forward")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.tertiary)
                    } label: {
                        Label("Send Feedback", systemImage: "envelope")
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
        .task {
            await loadCloudSyncStatus()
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

    private func loadCloudSyncStatus() async {
        do {
            let status = try await CKContainer.default().accountStatus()
            cloudSyncStatus = CloudSyncStatus(accountStatus: status)
        } catch {
            syncErrorMessage = error.localizedDescription
            cloudSyncStatus = .unknown
        }
    }

    private var lastSyncTitle: String {
        LastSyncFormatter.string(timestamp: lastCloudSyncAt)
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
        guard !isSyncing else {
            return
        }

        isSyncing = true
        Task {
            defer { isSyncing = false }
            syncErrorMessage = nil

            do {
                try await syncEngine.start()
                try await syncEngine.fetchChanges()
                tracking.reloadFromDatabase()
                lastCloudSyncAt = Date().timeIntervalSince1970
                cloudSyncStatus = .on
            } catch {
                cloudSyncStatus = CloudSyncStatus(error: error)
                syncErrorMessage = cloudSyncStatus == .unknown ? error.localizedDescription : nil
                debugPrint("Failed to sync tracking data from iCloud: \(error)")
            }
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
            LabeledContent {
                Image(systemName: "chevron.forward")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            } label: {
                Label(title, systemImage: systemImage)
            }
        }
        .buttonStyle(.plain)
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

private enum CloudSyncStatus: Equatable {
    case loading
    case on
    case unavailable
    case temporarilyUnavailable
    case restricted
    case unknown

    init(accountStatus: CKAccountStatus) {
        switch accountStatus {
        case .available:
            self = .on
        case .noAccount:
            self = .unavailable
        case .temporarilyUnavailable:
            self = .temporarilyUnavailable
        case .restricted:
            self = .restricted
        case .couldNotDetermine:
            self = .unknown
        @unknown default:
            self = .unknown
        }
    }

    init(error: Error) {
        guard let cloudKitError = error as? CKError else {
            self = .unknown
            return
        }

        switch cloudKitError.code {
        case .accountTemporarilyUnavailable:
            self = .temporarilyUnavailable
        case .notAuthenticated:
            self = .unavailable
        case .permissionFailure:
            self = .restricted
        default:
            self = .unknown
        }
    }

    var title: String {
        switch self {
        case .loading:
            "Checking..."
        case .on:
            "On"
        case .unavailable:
            "Unavailable"
        case .temporarilyUnavailable:
            "Temporarily Unavailable"
        case .restricted:
            "Restricted"
        case .unknown:
            "Unknown"
        }
    }

    var message: String? {
        switch self {
        case .temporarilyUnavailable:
            "iCloud is temporarily unavailable for this Apple Account. Try again later or check iCloud status in Settings."
        case .unavailable:
            "Sign in to iCloud in Settings to sync Tracker across your devices."
        case .restricted:
            "iCloud access is restricted for this device or Apple Account."
        case .unknown:
            "Tracker could not determine the current iCloud sync status."
        case .loading, .on:
            nil
        }
    }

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

private enum SettingsStorage {
    static let lastCloudSyncAtKey = "settings.lastCloudSyncAt"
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
    let syncEngine = try! SQLiteData.SyncEngine(
        for: database,
        tables: TrackedMediaRecordRow.self
    )

    NavigationStack {
        SettingsScreen()
    }
    .environment(SQLiteTrackingRepository(database: database))
    .environment(syncEngine)
}
