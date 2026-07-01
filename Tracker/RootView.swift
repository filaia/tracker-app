//
//  RootView.swift
//  Tracker
//
//  Created by Philip Zakharov on 17.05.2026.
//

import SwiftUI
import SQLiteData
import StoreKit

struct RootView: View {
    @AppStorage(OnboardingStorage.hasCompletedKey) private var hasCompletedOnboarding = false
    @Environment(\.requestReview) private var requestReview
    @Environment(\.scenePhase) private var scenePhase
    @Environment(CloudSyncCoordinator.self) private var cloudSyncCoordinator
    @Environment(CloudRestoreCoordinator.self) private var cloudRestoreCoordinator
    @Environment(SyncEngine.self) private var syncEngine
    @Environment(SQLiteTrackingRepository.self) private var tracking
    @State private var isCompletingOnboarding = false
    @State private var appReviewPrompt = AppReviewPromptCoordinator()
    @State private var appReviewPromptTask: Task<Void, Never>?

    var body: some View {
        let trackedMediaCount = tracking.profileSnapshot().trackedMediaCount

        Group {
            if hasCompletedOnboarding {
                TabBarView()
                    .transition(.opacity)
            } else {
                OnboardingScreen {
                    completeOnboarding()
                }
                .transition(.opacity)
            }
        }
        .onAppear {
            handleScenePhaseChange(scenePhase)
            requestReviewIfEligible(trackedMediaCount: trackedMediaCount)
        }
        .task(id: hasCompletedOnboarding) {
            guard !hasCompletedOnboarding else {
                return
            }

            await cloudRestoreCoordinator.prepareForOnboarding()
        }
        .onChange(of: syncEngine.isFetchingChanges) { wasFetching, isFetching in
            guard wasFetching, !isFetching else {
                return
            }

            cloudRestoreCoordinator.cloudFetchDidFinish()
        }
        .onChange(of: scenePhase) { _, phase in
            handleScenePhaseChange(phase)
            requestReviewIfEligible(trackedMediaCount: trackedMediaCount)
        }
        .onChange(of: trackedMediaCount) { _, count in
            requestReviewIfEligible(trackedMediaCount: count)
        }
    }

    private func completeOnboarding() {
        guard !isCompletingOnboarding else {
            return
        }

        isCompletingOnboarding = true
        Task {
            await cloudRestoreCoordinator.prepareForAppTransition()
            withAnimation(.easeInOut(duration: 0.25)) {
                hasCompletedOnboarding = true
            }
            await cloudRestoreCoordinator.synchronizeAfterOnboarding()
            isCompletingOnboarding = false
        }
    }

    private func handleScenePhaseChange(_ phase: ScenePhase) {
        switch phase {
        case .active:
            appReviewPrompt.appDidBecomeActive()
            scheduleReviewPromptCheck()
            syncWithCloudIfNeeded()
        case .inactive, .background:
            appReviewPrompt.appDidLeaveActiveState()
            cancelReviewPromptCheck()
        @unknown default:
            cancelReviewPromptCheck()
        }
    }

    private func syncWithCloudIfNeeded() {
        guard hasCompletedOnboarding else {
            return
        }

        Task {
            await cloudSyncCoordinator.syncIfNeeded(reason: .appForeground)
        }
    }

    private func scheduleReviewPromptCheck() {
        cancelReviewPromptCheck()

        guard let remainingDuration = appReviewPrompt.remainingActiveSessionDuration else {
            return
        }

        appReviewPromptTask = Task {
            let delay = UInt64(remainingDuration * 1_000_000_000)
            try? await Task.sleep(nanoseconds: delay)

            guard !Task.isCancelled else {
                return
            }

            requestReviewIfEligible(trackedMediaCount: tracking.profileSnapshot().trackedMediaCount)
        }
    }

    private func cancelReviewPromptCheck() {
        appReviewPromptTask?.cancel()
        appReviewPromptTask = nil
    }

    private func requestReviewIfEligible(trackedMediaCount: Int) {
        guard appReviewPrompt.canRequestReview(trackedMediaCount: trackedMediaCount) else {
            return
        }

        appReviewPrompt.recordReviewRequestAttempt()
        requestReview()
        cancelReviewPromptCheck()
    }
}

#Preview {
    let database = TrackingDatabase.previewDatabase()
    let tracking = SQLiteTrackingRepository(database: database)
    let syncEngine = try! SQLiteData.SyncEngine(
        for: database,
        tables: TrackedMediaRecordRow.self
    )

    RootView()
        .environment(NetworkingManager(service: MockTMDBNetworkingService()))
        .environment(tracking)
        .environment(syncEngine)
        .environment(CloudSyncCoordinator(syncEngine: syncEngine, tracking: tracking))
        .environment(CloudRestoreCoordinator(syncEngine: syncEngine, tracking: tracking))
}
