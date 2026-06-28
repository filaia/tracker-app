//
//  CloudRestoreCoordinator.swift
//  Tracker
//
//  Created by Philip Zakharov on 24.06.2026.
//

import CloudKit
import Foundation
import Observation
import SQLiteData

enum OnboardingStorage {
    nonisolated static let hasCompletedKey = "hasCompletedOnboarding"
}

enum TrackingCloudConfiguration {
    nonisolated static var containerIdentifier: String {
        "iCloud.\(Bundle.main.bundleIdentifier ?? "com.philipzakharov.seenbox")"
    }

    nonisolated static let zoneName = "co.pointfree.SQLiteData.defaultZone"
    nonisolated static let mediaRecordType = "trackedMedia"

    static var zone: CKRecordZone {
        CKRecordZone(zoneName: zoneName)
    }
}

protocol CloudTrackingLibraryChecking {
    func hasRemoteTrackingData() async throws -> Bool
}

struct CloudTrackingLibraryChecker: CloudTrackingLibraryChecking {
    private let container: CKContainer
    private let zoneID: CKRecordZone.ID

    init(
        containerIdentifier: String = TrackingCloudConfiguration.containerIdentifier,
        zoneName: String = TrackingCloudConfiguration.zoneName
    ) {
        container = CKContainer(identifier: containerIdentifier)
        zoneID = CKRecordZone.ID(zoneName: zoneName)
    }

    func hasRemoteTrackingData() async throws -> Bool {
        guard try await container.accountStatus() == .available else {
            return false
        }

        let query = CKQuery(
            recordType: TrackingCloudConfiguration.mediaRecordType,
            predicate: NSPredicate(value: true)
        )

        do {
            let result = try await container.privateCloudDatabase.records(
                matching: query,
                inZoneWith: zoneID,
                desiredKeys: [],
                resultsLimit: 1
            )
            return !result.matchResults.isEmpty
        } catch let error as CKError where error.code == .zoneNotFound || error.code == .unknownItem {
            return false
        }
    }
}

@Observable
@MainActor
final class CloudRestoreCoordinator {
    private(set) var isRestoring = false

    private let syncEngine: SyncEngine
    private let tracking: SQLiteTrackingRepository
    private let libraryChecker: any CloudTrackingLibraryChecking
    private var preflightTask: Task<Bool, Never>?

    init(
        syncEngine: SyncEngine,
        tracking: SQLiteTrackingRepository,
        libraryChecker: any CloudTrackingLibraryChecking = CloudTrackingLibraryChecker()
    ) {
        self.syncEngine = syncEngine
        self.tracking = tracking
        self.libraryChecker = libraryChecker
    }

    func prepareForOnboarding() async {
        _ = await shouldRestoreFromCloud()
    }

    func prepareForAppTransition() async {
        isRestoring = await shouldRestoreFromCloud()
    }

    func synchronizeAfterOnboarding() async {
        defer { isRestoring = false }

        do {
            try await syncEngine.start()
            try await syncEngine.fetchChanges()
        } catch {
            debugPrint("Failed to restore tracking data from iCloud: \(error)")
        }

        tracking.reloadFromDatabase()
    }

    func cloudFetchDidFinish() {
        tracking.reloadFromDatabase()
    }

    private func shouldRestoreFromCloud() async -> Bool {
        guard !tracking.hasTrackedMedia else {
            return false
        }

        if let preflightTask {
            return await preflightTask.value
        }

        let task = Task { [libraryChecker] in
            do {
                return try await libraryChecker.hasRemoteTrackingData()
            } catch {
                debugPrint("Failed to check iCloud tracking data: \(error)")
                return false
            }
        }
        preflightTask = task
        return await task.value
    }
}
