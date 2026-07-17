//
//  HomeTrackingSelector.swift
//  Tracker
//
//  Created by Philip Zakharov on 31.05.2026.
//

import Foundation

struct HomeTrackingSelector {
    private let calendar: Calendar

    init(calendar: Calendar = .current) {
        self.calendar = calendar
    }

    func snapshot(movieRecords: [TrackedMovieRecord],
                  seriesRecords: [TrackedSeriesRecord],
                  now: Date) -> HomeTrackingSnapshot {
        let visibleMovieRecords = movieRecords.filter(\.isFollowing)
        let seriesItems = seriesRecords
            .filter(\.isVisibleOnHome)
            .map { SeriesProgressProjector(calendar: calendar).homeItem(record: $0, now: now) }

        return HomeTrackingSnapshot(
            upcomingMovies: upcomingMovies(records: visibleMovieRecords, now: now),
            upcomingSeries: upcomingSeries(items: seriesItems),
            availableMovies: availableMovies(records: visibleMovieRecords, now: now),
            availableSeries: availableSeries(items: seriesItems)
        )
    }

    private func upcomingMovies(records: [TrackedMovieRecord], now: Date) -> [TrackedMovieRecord] {
        records
            .filter { isUpcoming($0, now: now) }
            .sorted { isUpcomingMovieOrderedChronologically($0, $1, now: now) }
    }

    private func availableMovies(records: [TrackedMovieRecord], now: Date) -> [TrackedMovieRecord] {
        records
            .filter { record in
                availability(for: record.snapshot, now: now).isVisibleInAvailable && !record.isWatched
            }
            .sorted { $0.snapshot.title < $1.snapshot.title }
    }

    private func upcomingSeries(items: [SeriesHomeItem]) -> [SeriesHomeItem] {
        items
            .filter { $0.nextAirDate != nil }
            .sorted(by: isUpcomingSeriesOrderedChronologically)
    }

    private func availableSeries(items: [SeriesHomeItem]) -> [SeriesHomeItem] {
        items
            .filter(\.isAvailable)
            .sorted(by: isOrderedByLastEpisodeMark)
    }

    private func isOrderedByLastEpisodeMark(_ lhs: SeriesHomeItem, _ rhs: SeriesHomeItem) -> Bool {
        switch (lhs.lastEpisodeMarkedAt, rhs.lastEpisodeMarkedAt) {
        case let (lhsDate?, rhsDate?) where lhsDate != rhsDate:
            return lhsDate > rhsDate
        case (_?, nil):
            return true
        case (nil, _?):
            return false
        default:
            return lhs.title < rhs.title
        }
    }

    private func isUpcoming(_ record: TrackedMovieRecord, now: Date) -> Bool {
        guard !record.isWatched else {
            return false
        }

        if availability(for: record.snapshot, now: now).releaseDate != nil {
            return true
        }

        return MovieAvailabilityPreference.current == .digital
            && record.snapshot.releaseDate != nil
            && record.snapshot.digitalReleaseDate == nil
    }

    private func isUpcomingMovieOrderedChronologically(
        _ lhs: TrackedMovieRecord,
        _ rhs: TrackedMovieRecord,
        now: Date
    ) -> Bool {
        let lhsDate = availability(for: lhs.snapshot, now: now).releaseDate
        let rhsDate = availability(for: rhs.snapshot, now: now).releaseDate

        if lhsDate != rhsDate {
            return (lhsDate ?? .distantFuture) < (rhsDate ?? .distantFuture)
        }

        return lhs.snapshot.title < rhs.snapshot.title
    }

    private func availability(for snapshot: TrackedMovieSnapshot, now: Date) -> ReleaseAvailability {
        MovieAvailabilityPolicy(calendar: calendar).availability(
            status: snapshot.tmdbStatus,
            releaseDate: snapshot.releaseDate,
            digitalReleaseDate: snapshot.digitalReleaseDate,
            preference: MovieAvailabilityPreference.current,
            now: now
        )
    }

    private func isUpcomingSeriesOrderedChronologically(
        _ lhs: SeriesHomeItem,
        _ rhs: SeriesHomeItem
    ) -> Bool {
        if lhs.nextAirDate != rhs.nextAirDate {
            return (lhs.nextAirDate ?? .distantFuture)
                < (rhs.nextAirDate ?? .distantFuture)
        }

        return lhs.title < rhs.title
    }
}
