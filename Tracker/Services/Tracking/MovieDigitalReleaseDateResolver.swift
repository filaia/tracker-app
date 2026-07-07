//
//  MovieDigitalReleaseDateResolver.swift
//  Tracker
//
//  Created by Philip Zakharov on 07.07.2026.
//

import Foundation

struct MovieDigitalReleaseDateResolver {
    private let dateParser: TMDBDateParser
    private let locale: Locale

    init(dateParser: TMDBDateParser = TMDBDateParser(), locale: Locale = .current) {
        self.dateParser = dateParser
        self.locale = locale
    }

    func digitalReleaseDate(from response: TMDBMovieReleaseDatesResponse) -> Date? {
        releaseDate(regionCode: preferredRegionCode, in: response)
            ?? releaseDate(regionCode: "US", in: response)
    }

    private var preferredRegionCode: String {
        // Today this follows the device region with a US fallback. If users need
        // region control later, expose this value as a Settings picker.
        locale.region?.identifier.uppercased() ?? "US"
    }

    private func releaseDate(regionCode: String, in response: TMDBMovieReleaseDatesResponse) -> Date? {
        response.results
            .first { $0.iso31661.localizedCaseInsensitiveCompare(regionCode) == .orderedSame }?
            .releaseDates
            .filter { $0.type == 4 }
            .compactMap { releaseDate in
                dateParser.date(from: String(releaseDate.releaseDate.prefix(10)))
            }
            .min()
    }
}
