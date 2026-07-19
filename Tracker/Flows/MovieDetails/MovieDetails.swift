//
//  MovieDetails.swift
//  Tracker
//
//  Created by Philip Zakharov on 30.05.2026.
//

import Foundation

struct MovieDetails {
    let id: Int
    let title: String
    let tagline: String?
    let overview: String?
    let posterPath: String?
    let backdropPath: String?
    let releaseDateText: String?
    let digitalReleaseDate: Date?
    let runtime: Int?
    let statusText: String?
    let genres: [TrackedGenreMetadata]
    let countries: [TrackedCountryMetadata]
    let productionCompanies: [TrackedProductionCompanyMetadata]
    let heroMetadata: String
    let headerImageURL: URL?
    let trailerURL: URL?
    let detailsSections: [DetailSection]
    let cast: [MoviePersonCredit]
    let crew: [MoviePersonCredit]
    let recommendedMovies: [MovieRecommendation]
}

struct MoviePersonCredit: Identifiable {
    let id: String
    let personId: Int
    let name: String
    let subtitle: String?
    let imageURL: URL?

    init(response: TMDBCastResponse, subtitle: String?, imageURLBuilder: TMDBImageURLBuilder) {
        personId = response.id
        id = response.creditId ?? "\(response.id)-\(subtitle ?? "")"
        name = response.name ?? response.originalName ?? "Unknown Person"
        self.subtitle = subtitle.nonEmptyValue
        imageURL = imageURLBuilder.url(path: response.profilePath, width: .poster)
    }
}

struct MovieRecommendation: Identifiable {
    let id: Int
    let title: String
    let imageURL: URL?

    init(response: TMDBRecommendationResultResponse, imageURLBuilder: TMDBImageURLBuilder) {
        id = response.id
        title = response.title ?? response.name ?? response.originalTitle ?? response.originalName ?? "Untitled"
        imageURL = imageURLBuilder.url(path: response.posterPath ?? response.backdropPath, width: .poster)
    }
}

struct MovieDetailsMapper {
    let imageURLBuilder: TMDBImageURLBuilder
    let moneyFormatter: MoneyFormatter

    init(imageURLBuilder: TMDBImageURLBuilder = TMDBImageURLBuilder(),
         moneyFormatter: MoneyFormatter = MoneyFormatter()) {
        self.imageURLBuilder = imageURLBuilder
        self.moneyFormatter = moneyFormatter
    }

    func map(_ response: TMDBMovieDetailsResponse, digitalReleaseDate: Date? = nil) -> MovieDetails {
        MovieDetails(
            id: response.id,
            title: title(from: response),
            tagline: response.tagline.nonEmptyValue,
            overview: response.overview.nonEmptyValue,
            posterPath: response.posterPath,
            backdropPath: response.backdropPath,
            releaseDateText: response.releaseDate.nonEmptyValue,
            digitalReleaseDate: digitalReleaseDate,
            runtime: response.runtime,
            statusText: response.status.nonEmptyValue,
            genres: genres(from: response),
            countries: countries(from: response),
            productionCompanies: productionCompanies(from: response),
            heroMetadata: heroMetadata(from: response),
            headerImageURL: imageURLBuilder.url(
                path: response.backdropPath ?? response.posterPath,
                width: .backdrop
            ),
            trailerURL: response.videos?.preferredTrailerURL,
            detailsSections: detailsSections(from: response, digitalReleaseDate: digitalReleaseDate),
            cast: cast(from: response),
            crew: crew(from: response),
            recommendedMovies: recommendedMovies(from: response)
        )
    }
}

private extension MovieDetailsMapper {
    func title(from response: TMDBMovieDetailsResponse) -> String {
        response.title ?? response.originalTitle ?? "Untitled"
    }

    func detailsSections(from response: TMDBMovieDetailsResponse, digitalReleaseDate: Date?) -> [DetailSection] {
        let releaseDate = TMDBDateParser().date(from: response.releaseDate)
        let rating = voteAverageText(for: response.voteAverage).map {
            [DetailItem(title: "Rating", value: $0)]
        } ?? []
        let detailValues: [(title: String, value: String?)] = [
            ("Status", response.status.nonEmptyValue),
            ("Country", country(for: response)),
            ("Theatrical Release", releaseDateText(for: releaseDate)),
            ("Digital Release", distinctDigitalReleaseDateText(digitalReleaseDate, releaseDate: releaseDate)),
        ]
        let details = detailValues.compactMap { item -> DetailItem? in
            guard let value = item.value else { return nil }
            return DetailItem(title: item.title, value: value)
        }
        let boxOfficeValues: [(title: String, value: String?)] = [
            ("Budget", moneyFormatter.abbreviatedString(for: response.budget)),
            ("Revenue", moneyFormatter.abbreviatedString(for: response.revenue))
        ]
        let boxOffice = boxOfficeValues.compactMap { item -> DetailItem? in
            guard let value = item.value else { return nil }
            return DetailItem(title: item.title, value: value)
        }
        let production = response.productionCompanies?.first.flatMap { company -> [DetailItem]? in
            guard !company.name.isEmpty else { return nil }
            return [DetailItem(title: "Production", value: company.name)]
        } ?? []

        return [
            DetailSection(items: rating),
            DetailSection(title: "Details", items: details),
            DetailSection(title: "Box Office", items: boxOffice),
            DetailSection(title: "Production", items: production)
        ]
    }

    func heroMetadata(from response: TMDBMovieDetailsResponse) -> String {
        var parts: [String] = []

        if let releaseDate = response.releaseDate.nonEmptyValue {
            parts.append(releaseDateText(for: TMDBDateParser().date(from: releaseDate)) ?? releaseDate)
        }

        if let genre = primaryGenre(from: response.genres) {
            parts.append(genre)
        }

        if let runtime = response.runtime, runtime > 0 {
            parts.append("\(runtime) min")
        }

        return parts.joined(separator: " • ")
    }

    func primaryGenre(from genres: [TMDBGenreResponse]?) -> String? {
        guard let genre = genres?.first?.name, !genre.isEmpty else {
            return nil
        }

        return genre
    }

    func cast(from response: TMDBMovieDetailsResponse) -> [MoviePersonCredit] {
        response.credits?.cast?.map {
            MoviePersonCredit(response: $0, subtitle: $0.character, imageURLBuilder: imageURLBuilder)
        } ?? []
    }

    func crew(from response: TMDBMovieDetailsResponse) -> [MoviePersonCredit] {
        response.credits?.crew?.map {
            MoviePersonCredit(response: $0, subtitle: $0.job, imageURLBuilder: imageURLBuilder)
        } ?? []
    }

    func recommendedMovies(from response: TMDBMovieDetailsResponse) -> [MovieRecommendation] {
        response.recommendations?.results.map {
            MovieRecommendation(response: $0, imageURLBuilder: imageURLBuilder)
        } ?? []
    }

    func voteAverageText(for voteAverage: Double?) -> String? {
        guard let voteAverage, voteAverage > 0 else { return nil }
        return voteAverage.formatted(.number.precision(.fractionLength(1)))
    }

    func releaseDateText(for date: Date?) -> String? {
        date?.formatted(date: .abbreviated, time: .omitted)
    }

    func distinctDigitalReleaseDateText(_ digitalReleaseDate: Date?, releaseDate: Date?) -> String? {
        guard let digitalReleaseDate else {
            return nil
        }

        if let releaseDate,
           Calendar.current.isDate(digitalReleaseDate, inSameDayAs: releaseDate) {
            return nil
        }

        return releaseDateText(for: digitalReleaseDate)
    }

    func country(for response: TMDBMovieDetailsResponse) -> String? {
        let countryCode = response.productionCountries?.first?.iso31661.nonEmptyValue
            ?? response.originCountry?.first.nonEmptyValue

        return countryCode == "US" ? "USA" : countryCode
    }

    func genres(from response: TMDBMovieDetailsResponse) -> [TrackedGenreMetadata] {
        let mediaID = TrackedMediaID.movie(response.id)
        return response.genres?.map {
            TrackedGenreMetadata(mediaID: mediaID, genreID: $0.id, name: $0.name)
        } ?? []
    }

    func countries(from response: TMDBMovieDetailsResponse) -> [TrackedCountryMetadata] {
        let mediaID = TrackedMediaID.movie(response.id)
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

    func productionCompanies(from response: TMDBMovieDetailsResponse) -> [TrackedProductionCompanyMetadata] {
        let mediaID = TrackedMediaID.movie(response.id)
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
