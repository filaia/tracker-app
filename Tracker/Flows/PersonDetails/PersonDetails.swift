//
//  PersonDetails.swift
//  Tracker
//
//  Created by Philip Zakharov on 30.05.2026.
//

import Foundation

struct PersonDetails {
    let id: Int
    let name: String
    let knownForDepartment: String?
    let biography: String?
    let heroMetadata: String
    let headerImageURL: URL?
    let knownFor: [PersonKnownForCredit]
}

struct PersonKnownForCredit: Identifiable {
    let id: Int
    let mediaType: MediaType?
    let title: String
    let subtitle: String?
    let imageURL: URL?

    init(response: TMDBPersonCombinedCreditResponse, imageURLBuilder: TMDBImageURLBuilder) {
        id = response.id
        mediaType = response.mediaType
        title = response.title ?? response.name ?? response.originalTitle ?? response.originalName ?? "Untitled"
        subtitle = response.character.nonEmptyValue
            ?? response.job.nonEmptyValue
            ?? response.department.nonEmptyValue
        imageURL = imageURLBuilder.url(path: response.posterPath ?? response.backdropPath, width: .poster)
    }
}

struct PersonDetailsMapper {
    let imageURLBuilder: TMDBImageURLBuilder

    init(imageURLBuilder: TMDBImageURLBuilder = TMDBImageURLBuilder()) {
        self.imageURLBuilder = imageURLBuilder
    }

    func map(_ response: TMDBPersonDetailsResponse) -> PersonDetails {
        PersonDetails(
            id: response.id,
            name: response.name ?? "Unknown Person",
            knownForDepartment: response.knownForDepartment.nonEmptyValue,
            biography: response.biography.nonEmptyValue,
            heroMetadata: heroMetadata(from: response),
            headerImageURL: imageURLBuilder.url(path: response.profilePath, width: .poster),
            knownFor: knownFor(from: response)
        )
    }
}

private extension PersonDetailsMapper {
    func heroMetadata(from response: TMDBPersonDetailsResponse) -> String {
        [
            formattedBirthday(response.birthday),
            response.placeOfBirth.nonEmptyValue
        ]
        .compactMap(\.self)
        .joined(separator: " • ")
    }

    func formattedBirthday(_ value: String?) -> String? {
        guard let value = value.nonEmptyValue else {
            return nil
        }

        guard let date = TMDBDateParser().date(from: value) else {
            return value
        }

        return date.formatted(Date.FormatStyle.dateTime.month(.abbreviated).day().year())
    }

    func knownFor(from response: TMDBPersonDetailsResponse) -> [PersonKnownForCredit] {
        let items = (response.combinedCredits?.cast ?? []) + (response.combinedCredits?.crew ?? [])
        var seenIDs = Set<Int>()

        return items
            .filter { item in
                seenIDs.insert(item.id).inserted
            }
            .map {
                PersonKnownForCredit(response: $0, imageURLBuilder: imageURLBuilder)
            }
    }
}
