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
            upcomingMovies: upcomingMovies(records: visibleMovieRecords),
            upcomingSeries: upcomingSeries(items: seriesItems),
            availableMovies: availableMovies(records: visibleMovieRecords),
            availableSeries: availableSeries(items: seriesItems)
        )
    }

    private func upcomingMovies(records: [TrackedMovieRecord]) -> [TrackedMovieRecord] {
        records
            .filter(isUpcoming)
            .sorted(by: isUpcomingMovieOrderedChronologically)
    }

    private func availableMovies(records: [TrackedMovieRecord]) -> [TrackedMovieRecord] {
        records
            .filter { record in
                record.snapshot.availability.isVisibleInAvailable && !record.isWatched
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

    private func isUpcoming(_ record: TrackedMovieRecord) -> Bool {
        guard !record.isWatched else {
            return false
        }

        return record.snapshot.availability.releaseDate != nil
    }

    private func isUpcomingMovieOrderedChronologically(
        _ lhs: TrackedMovieRecord,
        _ rhs: TrackedMovieRecord
    ) -> Bool {
        if lhs.snapshot.releaseDate != rhs.snapshot.releaseDate {
            return (lhs.snapshot.releaseDate ?? .distantFuture)
                < (rhs.snapshot.releaseDate ?? .distantFuture)
        }

        return lhs.snapshot.title < rhs.snapshot.title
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
