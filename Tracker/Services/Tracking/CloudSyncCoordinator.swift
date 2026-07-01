//
//  CloudSyncCoordinator.swift
//  Tracker
//
//  Created by Philip Zakharov on 01.07.2026.
//

import CloudKit
import Foundation
import Observation
import SQLiteData

enum CloudSyncReason {
    case appForeground
    case manual
}

enum CloudSyncStatus: Equatable {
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
}

enum SettingsStorage {
    nonisolated static let lastCloudSyncAtKey = "settings.lastCloudSyncAt"
}

@Observable
@MainActor
final class CloudSyncCoordinator {
    private(set) var isSyncing = false
    private(set) var cloudSyncStatus = CloudSyncStatus.loading
    private(set) var syncErrorMessage: String?

    private let syncEngine: SyncEngine
    private let tracking: SQLiteTrackingRepository
    private let container: CKContainer
    private let userDefaults: UserDefaults
    private let foregroundSyncInterval: TimeInterval

    init(
        syncEngine: SyncEngine,
        tracking: SQLiteTrackingRepository,
        container: CKContainer = CKContainer(identifier: TrackingCloudConfiguration.containerIdentifier),
        userDefaults: UserDefaults = .standard,
        foregroundSyncInterval: TimeInterval = 15 * 60
    ) {
        self.syncEngine = syncEngine
        self.tracking = tracking
        self.container = container
        self.userDefaults = userDefaults
        self.foregroundSyncInterval = foregroundSyncInterval
    }

    var lastCloudSyncAt: TimeInterval {
        userDefaults.double(forKey: SettingsStorage.lastCloudSyncAtKey)
    }

    func loadCloudSyncStatus() async {
        do {
            let status = try await container.accountStatus()
            cloudSyncStatus = CloudSyncStatus(accountStatus: status)
        } catch {
            syncErrorMessage = error.localizedDescription
            cloudSyncStatus = .unknown
        }
    }

    func syncIfNeeded(reason: CloudSyncReason) async {
        switch reason {
        case .appForeground:
            guard shouldSyncOnForeground() else {
                return
            }
        case .manual:
            break
        }

        await sync()
    }

    func syncNow() async {
        await syncIfNeeded(reason: .manual)
    }

    private func shouldSyncOnForeground(now: Date = Date()) -> Bool {
        guard !isSyncing, !syncEngine.isSynchronizing else {
            return false
        }

        let lastSync = lastCloudSyncAt
        guard lastSync > 0 else {
            return true
        }

        return now.timeIntervalSince1970 - lastSync >= foregroundSyncInterval
    }

    private func sync() async {
        guard !isSyncing else {
            return
        }

        isSyncing = true
        defer { isSyncing = false }
        syncErrorMessage = nil

        do {
            let accountStatus = try await container.accountStatus()
            cloudSyncStatus = CloudSyncStatus(accountStatus: accountStatus)
            guard accountStatus == .available else {
                return
            }

            try await syncEngine.start()
            try await syncEngine.syncChanges()
            tracking.reloadFromDatabase()
            userDefaults.set(
                Date().timeIntervalSince1970,
                forKey: SettingsStorage.lastCloudSyncAtKey
            )
            cloudSyncStatus = .on
        } catch {
            cloudSyncStatus = CloudSyncStatus(error: error)
            syncErrorMessage = cloudSyncStatus == .unknown ? error.localizedDescription : nil
            debugPrint("Failed to sync tracking data from iCloud: \(error)")
        }
    }
}
