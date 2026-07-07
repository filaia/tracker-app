//
//  MovieAvailabilityPolicy.swift
//  Tracker
//
//  Created by Philip Zakharov on 31.05.2026.
//

import Foundation

struct MovieAvailabilityPolicy {
    private let calendar: Calendar

    init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    func availability(
        status: String?,
        releaseDate: Date?,
        digitalReleaseDate: Date? = nil,
        preference: MovieAvailabilityPreference = .theatrical,
        now: Date
    ) -> ReleaseAvailability {
        if isCancelled(status) {
            return .cancelled
        }

        guard let releaseDate = effectiveReleaseDate(
            theatricalReleaseDate: releaseDate,
            digitalReleaseDate: digitalReleaseDate,
            preference: preference
        ) else {
            return normalized(status) == nil ? .unknown : .unreleasedUnknownDate
        }

        if calendar.startOfDay(for: releaseDate) > calendar.startOfDay(for: now) {
            return .unreleased(releaseDate)
        }

        guard isKnownAvailableStatus(status) else {
            return .unknown
        }

        return .available
    }

    func effectiveReleaseDate(
        theatricalReleaseDate: Date?,
        digitalReleaseDate: Date?,
        preference: MovieAvailabilityPreference
    ) -> Date? {
        switch preference {
        case .theatrical:
            theatricalReleaseDate
        case .digital:
            digitalReleaseDate ?? theatricalReleaseDate
        }
    }

    private func isCancelled(_ status: String?) -> Bool {
        normalized(status)?.localizedCaseInsensitiveCompare("Canceled") == .orderedSame
            || normalized(status)?.localizedCaseInsensitiveCompare("Cancelled") == .orderedSame
    }

    private func isKnownAvailableStatus(_ status: String?) -> Bool {
        guard let status = normalized(status) else {
            return true
        }

        return status.localizedCaseInsensitiveCompare("Released") == .orderedSame
    }

    private func normalized(_ status: String?) -> String? {
        let value = status?.trimmingCharacters(in: .whitespacesAndNewlines)
        return value?.isEmpty == false ? value : nil
    }
}
