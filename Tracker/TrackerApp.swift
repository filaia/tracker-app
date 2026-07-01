//
//  TrackerApp.swift
//  Tracker
//
//  Created by Philip Zakharov on 17.05.2026.
//

import SwiftUI
import SQLiteData

@main
struct TrackerApp: App {
    @State private var networking: NetworkingManager
    @State private var tracking: SQLiteTrackingRepository
    @State private var syncEngine: SyncEngine
    @State private var cloudSyncCoordinator: CloudSyncCoordinator
    @State private var cloudRestoreCoordinator: CloudRestoreCoordinator
    
    init() {
        KingfisherCacheConfigurator.configureDefaultCache()
        let hasCompletedOnboarding = UserDefaults.standard.bool(
            forKey: OnboardingStorage.hasCompletedKey
        )
        let trackingStore = try! TrackingDatabase.liveStore(
            startImmediately: hasCompletedOnboarding
        )
        let networking = NetworkingManager(service: TMDBNetworkingService())
        let tracking = SQLiteTrackingRepository(database: trackingStore.database)
        let syncEngine = trackingStore.syncEngine

        self.networking = networking
        self.tracking = tracking
        self.syncEngine = syncEngine
        cloudSyncCoordinator = CloudSyncCoordinator(
            syncEngine: syncEngine,
            tracking: tracking
        )
        cloudRestoreCoordinator = CloudRestoreCoordinator(
            syncEngine: syncEngine,
            tracking: tracking
        )
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(networking)
                .environment(tracking)
                .environment(syncEngine)
                .environment(cloudSyncCoordinator)
                .environment(cloudRestoreCoordinator)
        }
    }
}
