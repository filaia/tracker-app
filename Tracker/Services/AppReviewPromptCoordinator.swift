//
//  AppReviewPromptCoordinator.swift
//  Tracker
//
//  Created by Philip Zakharov on 25.06.2026.
//

import Foundation

struct AppReviewPromptCoordinator {
    private enum StorageKey {
        static let firstLaunchDate = "appReviewPrompt.firstLaunchDate"
        static let hasRequestedReview = "appReviewPrompt.hasRequestedReview"
    }

    private static let minimumTrackedMediaCount = 10
    private static let minimumActiveSessionDuration: TimeInterval = 60
    private static let minimumDaysSinceFirstLaunch = 3

    private let userDefaults: UserDefaults
    private var activeSessionStartedAt: Date?

    init(userDefaults: UserDefaults = .standard, now: Date = Date()) {
        self.userDefaults = userDefaults

        guard userDefaults.object(forKey: StorageKey.firstLaunchDate) == nil else {
            return
        }

        userDefaults.set(now, forKey: StorageKey.firstLaunchDate)
    }

    var hasRequestedReview: Bool {
        userDefaults.bool(forKey: StorageKey.hasRequestedReview)
    }

    var remainingActiveSessionDuration: TimeInterval? {
        guard let activeSessionStartedAt else {
            return nil
        }

        let elapsedDuration = Date().timeIntervalSince(activeSessionStartedAt)
        return max(Self.minimumActiveSessionDuration - elapsedDuration, 0)
    }

    mutating func appDidBecomeActive(now: Date = Date()) {
        guard activeSessionStartedAt == nil else {
            return
        }

        activeSessionStartedAt = now
    }

    mutating func appDidLeaveActiveState() {
        activeSessionStartedAt = nil
    }

    func canRequestReview(trackedMediaCount: Int, now: Date = Date()) -> Bool {
        !hasRequestedReview
            && trackedMediaCount > Self.minimumTrackedMediaCount
            && hasMetActiveSessionRequirement(now: now)
            && hasMetFirstLaunchRequirement(now: now)
    }

    func recordReviewRequestAttempt() {
        userDefaults.set(true, forKey: StorageKey.hasRequestedReview)
    }

    private func hasMetActiveSessionRequirement(now: Date) -> Bool {
        guard let activeSessionStartedAt else {
            return false
        }

        return now.timeIntervalSince(activeSessionStartedAt) >= Self.minimumActiveSessionDuration
    }

    private func hasMetFirstLaunchRequirement(now: Date) -> Bool {
        guard let firstLaunchDate = userDefaults.object(forKey: StorageKey.firstLaunchDate) as? Date else {
            return false
        }

        let calendar = Calendar.current
        let daysSinceFirstLaunch = calendar.dateComponents([.day], from: firstLaunchDate, to: now).day ?? 0
        return daysSinceFirstLaunch >= Self.minimumDaysSinceFirstLaunch
    }
}
