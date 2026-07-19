//
//  SeriesDetails.swift
//  Tracker
//
//  Created by Philip Zakharov on 30.05.2026.
//

import Foundation

struct SeriesDetails {
    let id: Int
    let title: String
    let tagline: String?
    let overview: String?
    let firstAirDate: Date?
    let genres: [TrackedGenreMetadata]
    let countries: [TrackedCountryMetadata]
    let productionCompanies: [TrackedProductionCompanyMetadata]
    let heroMetadata: String
    let headerImageURL: URL?
    let trailerURL: URL?
    let detailsItems: [DetailItem]
    let cast: [MoviePersonCredit]
    let crew: [MoviePersonCredit]
    let seasons: [SeriesSeason]
    let recommendedSeries: [SeriesRecommendation]
}

struct SeriesSeason: Identifiable {
    enum Availability {
        case available
        case announced
        case scheduled(year: String)

        var allowsEpisodeNavigation: Bool {
            if case .available = self {
                return true
            }
            return false
        }
    }

    let id: Int
    let seasonNumber: Int
    let title: String
    let subtitle: String
    let imageURL: URL?
    let availability: Availability
    let episodeCount: Int

    init(response: TMDBSeasonResponse, imageURLBuilder: TMDBImageURLBuilder) {
        id = response.id
        seasonNumber = response.seasonNumber ?? 0
        title = response.name ?? "Season \(seasonNumber)"
        imageURL = imageURLBuilder.url(path: response.posterPath, width: .poster)
        episodeCount = max(response.episodeCount ?? 0, 0)

        if let episodeCount = response.episodeCount, episodeCount > 0 {
            availability = .available
            subtitle = Self.availableSubtitle(
                episodeCount: episodeCount,
                airDate: response.airDate
            )
        } else if let airDate = response.airDate.nonEmptyValue {
            let year = String(airDate.prefix(4))
            availability = .scheduled(year: year)
            subtitle = "Coming \(year)"
        } else {
            availability = .announced
            subtitle = "Announced • Date TBA"
        }
    }

    private static func availableSubtitle(episodeCount: Int, airDate: String?) -> String {
        var parts = ["\(episodeCount) episodes"]
        if let airDate = airDate.nonEmptyValue {
            parts.append(String(airDate.prefix(4)))
        }
        return parts.joined(separator: " • ")
    }
}

struct SeasonWatchProgress {
    let watchedEpisodeCount: Int
    let totalEpisodeCount: Int

    init(season: SeriesSeason, record: TrackedSeriesRecord?) {
        guard let record else {
            watchedEpisodeCount = 0
            totalEpisodeCount = season.episodeCount
            return
        }

        let episodes = record.episodes.filter { $0.seasonNumber == season.seasonNumber }
        totalEpisodeCount = episodes.count
        watchedEpisodeCount = episodes.count { record.watchedEpisodeIDs.contains($0.id) }
    }

    var symbolSystemName: String {
        guard totalEpisodeCount > 0, watchedEpisodeCount > 0 else {
            return "moonphase.new.moon.inverse"
        }

        guard !isFullyWatched else {
            return "checkmark.circle.fill"
        }

        let watchedCount = min(watchedEpisodeCount, totalEpisodeCount)
        let progress = Double(watchedCount) / Double(totalEpisodeCount)

        switch progress {
        case ...(1.0 / 3.0):
            return "moonphase.waning.crescent.inverse"
        case ...(2.0 / 3.0):
            return "moonphase.last.quarter.inverse"
        default:
            return "moonphase.waning.gibbous.inverse"
        }
    }

    private var isFullyWatched: Bool {
        totalEpisodeCount > 0 && watchedEpisodeCount >= totalEpisodeCount
    }

}

struct SeriesRecommendation: Identifiable {
    let id: Int
    let title: String
    let imageURL: URL?

    init(response: TMDBRecommendationResultResponse, imageURLBuilder: TMDBImageURLBuilder) {
        id = response.id
        title = response.name ?? response.title ?? response.originalName ?? response.originalTitle ?? "Untitled"
        imageURL = imageURLBuilder.url(path: response.posterPath ?? response.backdropPath, width: .poster)
    }
}

struct SeriesDetailsMapper {
    let imageURLBuilder: TMDBImageURLBuilder
    let dateParser: TMDBDateParser

    init(imageURLBuilder: TMDBImageURLBuilder = TMDBImageURLBuilder(),
         dateParser: TMDBDateParser = TMDBDateParser()) {
        self.imageURLBuilder = imageURLBuilder
        self.dateParser = dateParser
    }

    func map(_ response: TMDBSeriesDetailsResponse) -> SeriesDetails {
        SeriesDetails(
            id: response.id,
            title: title(from: response),
            tagline: response.tagline.nonEmptyValue,
            overview: response.overview.nonEmptyValue,
            firstAirDate: dateParser.date(from: response.firstAirDate),
            genres: genres(from: response),
            countries: countries(from: response),
            productionCompanies: productionCompanies(from: response),
            heroMetadata: heroMetadata(from: response),
            headerImageURL: imageURLBuilder.url(
                path: response.backdropPath ?? response.posterPath,
                width: .backdrop
            ),
            trailerURL: response.videos?.preferredTrailerURL,
            detailsItems: detailsItems(from: response),
            cast: cast(from: response),
            crew: crew(from: response),
            seasons: seasons(from: response),
            recommendedSeries: recommendedSeries(from: response)
        )
    }
}

private extension SeriesDetailsMapper {
    func title(from response: TMDBSeriesDetailsResponse) -> String {
        response.name ?? response.originalName ?? "Untitled"
    }

    func heroMetadata(from response: TMDBSeriesDetailsResponse) -> String {
        var parts: [String] = []

        if let firstAirDate = response.firstAirDate.nonEmptyValue {
            parts.append(firstAirDateText(for: dateParser.date(from: firstAirDate)) ?? firstAirDate)
        }

        if let genre = primaryGenre(from: response.genres) {
            parts.append(genre)
        }

        if let seasons = response.numberOfSeasons, seasons > 0 {
            parts.append(seasons == 1 ? "1 season" : "\(seasons) seasons")
        }

        if let status = notableStatus(response.status) {
            parts.append(status)
        }

        return parts.joined(separator: " • ")
    }

    func primaryGenre(from genres: [TMDBGenreResponse]?) -> String? {
        guard let genre = genres?.first?.name, !genre.isEmpty else {
            return nil
        }

        return genre
    }

    func notableStatus(_ status: String?) -> String? {
        guard let status = status.nonEmptyValue else {
            return nil
        }

        switch status.lowercased() {
        case "ended", "canceled", "cancelled":
            return status
        default:
            return nil
        }
    }

    func statusText(for status: String?) -> String? {
        guard let status = status.nonEmptyValue else {
            return nil
        }

        return status.caseInsensitiveCompare("Returning Series") == .orderedSame
            ? "Returning"
            : status
    }

    func firstAirDateText(for date: Date?) -> String? {
        date?.formatted(date: .abbreviated, time: .omitted)
    }

    func detailsItems(from response: TMDBSeriesDetailsResponse) -> [DetailItem] {
        let values: [(title: String, value: String?)] = [
            ("Rating", voteAverageText(for: response.voteAverage)),
            ("Status", statusText(for: response.status)),
            ("First Aired", firstAirDateText(for: dateParser.date(from: response.firstAirDate))),
            episodeDetail(for: response),
            ("Country", country(for: response)),
            ("Seasons", countText(for: response.numberOfSeasons)),
            ("Episodes", countText(for: response.numberOfEpisodes)),
            ("Network", response.networks?.first?.name)
        ]

        return values.compactMap { item in
            guard let value = item.value else { return nil }
            return DetailItem(title: item.title, value: value)
        }
    }

    func cast(from response: TMDBSeriesDetailsResponse) -> [MoviePersonCredit] {
        response.credits?.cast?.map {
            MoviePersonCredit(response: $0, subtitle: $0.character, imageURLBuilder: imageURLBuilder)
        } ?? []
    }

    func crew(from response: TMDBSeriesDetailsResponse) -> [MoviePersonCredit] {
        response.credits?.crew?.map {
            MoviePersonCredit(response: $0, subtitle: $0.job, imageURLBuilder: imageURLBuilder)
        } ?? []
    }

    func seasons(from response: TMDBSeriesDetailsResponse) -> [SeriesSeason] {
        response.seasons?
            .filter { ($0.seasonNumber ?? 0) > 0 }
            .map {
                SeriesSeason(response: $0, imageURLBuilder: imageURLBuilder)
            } ?? []
    }

    func recommendedSeries(from response: TMDBSeriesDetailsResponse) -> [SeriesRecommendation] {
        response.recommendations?.results.map {
            SeriesRecommendation(response: $0, imageURLBuilder: imageURLBuilder)
        } ?? []
    }

    func voteAverageText(for voteAverage: Double?) -> String? {
        guard let voteAverage, voteAverage > 0 else { return nil }
        return voteAverage.formatted(.number.precision(.fractionLength(1)))
    }

    func countText(for count: Int?) -> String? {
        guard let count, count > 0 else { return nil }
        return "\(count)"
    }

    func country(for response: TMDBSeriesDetailsResponse) -> String? {
        let countryCodes = response.productionCountries?
            .compactMap(\.iso31661)
            .filter { !$0.isEmpty }
            ?? response.originCountry ?? []

        let countries = countryCodes.prefix(2).map(countryName(for:))
        return countries.isEmpty ? nil : countries.joined(separator: " · ")
    }

    func countryName(for code: String) -> String {
        switch code {
        case "US": "USA"
        case "GB": "UK"
        default: code
        }
    }

    func episodeDetail(for response: TMDBSeriesDetailsResponse) -> (title: String, value: String?) {
        let firstAirDate = dateParser.date(from: response.firstAirDate)

        if let nextEpisode = response.nextEpisodeToAir,
           let value = firstAirDateText(for: dateParser.date(from: nextEpisode.airDate)),
           !isEpisode(nextEpisode, onSameDayAs: firstAirDate) {
            return ("Next Episode", value)
        }

        if ["ended", "canceled", "cancelled"].contains(response.status?.lowercased()),
           let lastEpisode = response.lastEpisodeToAir,
           let value = firstAirDateText(for: dateParser.date(from: lastEpisode.airDate)) {
            return ("Final Episode", value)
        }

        return ("", nil)
    }

    func isEpisode(_ episode: TMDBLastEpisodeToAirResponse, onSameDayAs date: Date?) -> Bool {
        guard let episodeDate = dateParser.date(from: episode.airDate), let date else {
            return false
        }

        return Calendar.current.isDate(episodeDate, inSameDayAs: date)
    }

    func genres(from response: TMDBSeriesDetailsResponse) -> [TrackedGenreMetadata] {
        let mediaID = TrackedMediaID.series(response.id)
        return response.genres?.map {
            TrackedGenreMetadata(mediaID: mediaID, genreID: $0.id, name: $0.name)
        } ?? []
    }

    func countries(from response: TMDBSeriesDetailsResponse) -> [TrackedCountryMetadata] {
        let mediaID = TrackedMediaID.series(response.id)
        if let countries = response.productionCountries?.compactMap({ country -> TrackedCountryMetadata? in
            guard let code = country.iso31661, !code.isEmpty else { return nil }
            let name = country.name.nonEmptyValue ?? code
            return TrackedCountryMetadata(mediaID: mediaID, countryCode: code, name: name)
        }), !countries.isEmpty {
            return countries
        }

        return response.originCountry?.map {
            TrackedCountryMetadata(mediaID: mediaID, countryCode: $0, name: $0)
        } ?? []
    }

    func productionCompanies(from response: TMDBSeriesDetailsResponse) -> [TrackedProductionCompanyMetadata] {
        let mediaID = TrackedMediaID.series(response.id)
        return response.productionCompanies?.map {
            TrackedProductionCompanyMetadata(
                mediaID: mediaID,
                productionCompanyID: $0.id,
                name: $0.name,
                logoPath: $0.logoPath,
                originCountry: $0.originCountry
            )
        } ?? []
    }
}
