//
//  Explore.swift
//  Tracker
//
//  Created by Philip Zakharov on 31.05.2026.
//

import Foundation

struct ExploreItem: Identifiable {
    let id: String
    let title: String
    let imageURL: URL?
    let destination: ExploreDestination?

    init(id: Int, mediaType: MediaType?, title: String, imageURL: URL?, destination: ExploreDestination?) {
        self.id = "\(mediaType?.rawValue ?? "unknown")-\(id)"
        self.title = title
        self.imageURL = imageURL
        self.destination = destination
    }
}

enum ExploreDestination: Equatable {
    case movie(id: Int)
    case series(id: Int)
    case person(id: Int)
}

enum ExploreMediaKind: String, CaseIterable, Identifiable {
    case movies
    case tv

    var id: String { rawValue }

    var title: String {
        switch self {
        case .movies: "Movies"
        case .tv: "TV"
        }
    }
}

enum ExploreLoadingState: Equatable {
    case initial
    case loading
    case loadingMore
    case loaded
    case initialLoadError(String)
    case loadMoreError(String)
}

struct ExploreSearchState {
    var query = ""
    var results: [ExploreItem] = []
    var loadingState: ExploreLoadingState = .initial
    var currentPage = 1
    var totalPages = 1
    var totalResults = 0

    var hasLoadedCurrentQuery: Bool {
        guard query.isEmpty == false else {
            return false
        }

        switch loadingState {
        case .loaded, .loadingMore, .loadMoreError:
            return true
        case .initial, .loading, .initialLoadError:
            return false
        }
    }

    mutating func reset() {
        query = ""
        results = []
        loadingState = .initial
        currentPage = 1
        totalPages = 1
        totalResults = 0
    }
}

struct ExploreMapper {
    let imageURLBuilder: TMDBImageURLBuilder

    init(imageURLBuilder: TMDBImageURLBuilder = TMDBImageURLBuilder()) {
        self.imageURLBuilder = imageURLBuilder
    }

    func mapTrending(_ response: TMDBTrendingAllResponse) -> [ExploreItem] {
        response.results.map(mapTrendingItem)
    }

    func mapSearch(_ response: TMDBSearchResponse) -> [ExploreItem] {
        response.results.map(mapSearchItem)
    }

    func mapDiscovery(_ response: TMDBDiscoveryResponse, fallbackKind: ExploreMediaKind) -> [ExploreItem] {
        response.results.map { mapDiscoveryItem($0, fallbackKind: fallbackKind) }
    }
}

private extension ExploreMapper {
    func mapTrendingItem(_ response: TMDBTrendingResultResponse) -> ExploreItem {
        ExploreItem(
            id: response.id,
            mediaType: response.mediaType,
            title: title(
                response.title,
                response.name,
                response.originalTitle,
                response.originalName
            ),
            imageURL: imageURLBuilder.url(path: response.posterPath ?? response.backdropPath, width: .poster),
            destination: destination(id: response.id, mediaType: response.mediaType)
        )
    }

    func mapSearchItem(_ response: TMDBSearchResultResponse) -> ExploreItem {
        ExploreItem(
            id: response.id,
            mediaType: response.mediaType,
            title: title(
                response.title,
                response.name,
                response.originalTitle,
                response.originalName
            ),
            imageURL: imageURLBuilder.url(path: response.posterPath ?? response.profilePath, width: .poster),
            destination: destination(id: response.id, mediaType: response.mediaType)
        )
    }

    func mapDiscoveryItem(_ response: TMDBDiscoveryResultResponse, fallbackKind: ExploreMediaKind) -> ExploreItem {
        let mediaType = response.mediaType ?? mediaType(for: fallbackKind)

        return ExploreItem(
            id: response.id,
            mediaType: mediaType,
            title: title(
                response.title,
                response.name,
                response.originalTitle,
                response.originalName
            ),
            imageURL: imageURLBuilder.url(path: response.posterPath ?? response.profilePath, width: .poster),
            destination: destination(id: response.id, mediaType: mediaType)
        )
    }

    func title(_ values: String?...) -> String {
        values.compactMap(\.nonEmptyValue).first ?? "Untitled"
    }

    func destination(id: Int, mediaType: MediaType) -> ExploreDestination? {
        switch mediaType {
        case .movie:
            return .movie(id: id)
        case .tv:
            return .series(id: id)
        case .person:
            return .person(id: id)
        case .unknown:
            return nil
        }
    }

    func mediaType(for kind: ExploreMediaKind) -> MediaType {
        switch kind {
        case .movies:
            return .movie
        case .tv:
            return .tv
        }
    }
}
