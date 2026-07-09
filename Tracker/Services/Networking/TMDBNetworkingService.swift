//
//  TMDBNetworkingService.swift
//  Tracker
//
//  Created by Philip Zakharov on 18.05.2026.
//

import Foundation

final class TMDBNetworkingService: NetworkingServiceProtocol {
    private let client = APIClient()

    private let baseURL: URL
    private let appKey: String

    init(
        baseURL: URL = AppConfiguration.current.workerBaseURL,
        appKey: String = AppConfiguration.current.workerAppKey
    ) {
        self.baseURL = baseURL
        self.appKey = appKey
    }

    @discardableResult
    func searchMulti(query: String, page: Int) async throws -> TMDBSearchResponse {
        try await fetch(endpoint: SearchMultiEndpoint(query: query,
                                          page: page,
                                          appKey: appKey),
                        type: TMDBSearchResponse.self)
    }

    func fetchPopularMovies(page: Int) async throws -> TMDBDiscoveryResponse {
        try await fetch(endpoint: PopularMoviesEndpoint(page: page,
                                                        appKey: appKey),
                        type: TMDBDiscoveryResponse.self)
    }

    func fetchPopularTVs(page: Int) async throws -> TMDBDiscoveryResponse {
        try await fetch(endpoint: PopularTVsEndpoint(page: page,
                                                     appKey: appKey),
                        type: TMDBDiscoveryResponse.self)
    }
    
    func fetchTrendingAll(window: TrendingWindow, page: Int) async throws -> TMDBTrendingAllResponse {
        try await fetch(endpoint: TrendingAllEndpoint(window: window,
                                                      page: page,
                                                      appKey: appKey),
                        type: TMDBTrendingAllResponse.self)
    }

    func discoverMovies(genreIDs: [Int], page: Int, watchProviderID: Int?, watchRegion: String) async throws -> TMDBDiscoveryResponse {
        try await fetch(endpoint: DiscoverMoviesEndpoint(genreIDs: genreIDs,
                                                         watchProviderID: watchProviderID,
                                                         watchRegion: watchRegion,
                                                         page: page,
                                                         appKey: appKey),
                        type: TMDBDiscoveryResponse.self)
    }

    func discoverTVs(genreIDs: [Int], page: Int, watchProviderID: Int?, watchRegion: String) async throws -> TMDBDiscoveryResponse {
        try await fetch(endpoint: DiscoverTVsEndpoint(genreIDs: genreIDs,
                                                      watchProviderID: watchProviderID,
                                                      watchRegion: watchRegion,
                                                      page: page,
                                                      appKey: appKey),
                        type: TMDBDiscoveryResponse.self)
    }
    
    func fetchMovieDetails(id: Int) async throws -> TMDBMovieDetailsResponse {
        try await fetch(endpoint: MovieDetailsEndpoint(id: id,
                                                       appKey: appKey),
                        type: TMDBMovieDetailsResponse.self)
    }

    func fetchMovieReleaseDates(id: Int) async throws -> TMDBMovieReleaseDatesResponse {
        try await fetch(endpoint: MovieReleaseDatesEndpoint(id: id,
                                                            appKey: appKey),
                        type: TMDBMovieReleaseDatesResponse.self)
    }

    func fetchSeriesDetails(id: Int) async throws -> TMDBSeriesDetailsResponse {
        try await fetch(endpoint: SeriesDetailsEndpoint(id: id,
                                                        appKey: appKey),
                        type: TMDBSeriesDetailsResponse.self)
    }

    func fetchSeriesSeasonDetails(seriesId: Int, seasonNumber: Int) async throws -> TMDBSeriesSeasonsDetailsResponse {
        try await fetch(endpoint: SeriesSeasonDetailsEndpoint(seriesId: seriesId,
                                                              seasonNumber: seasonNumber,
                                                              appKey: appKey),
                        type: TMDBSeriesSeasonsDetailsResponse.self)
    }

    func fetchPersonDetails(id: Int) async throws -> TMDBPersonDetailsResponse {
        try await fetch(endpoint: PersonDetailsEndpoint(id: id,
                                                        appKey: appKey),
                        type: TMDBPersonDetailsResponse.self)
    }
}

private extension TMDBNetworkingService {
    func fetch<Response: Decodable & Sendable>(endpoint: Endpoint,
                                               type: Response.Type) async throws -> Response {
        let request = try endpoint.makeRequest(baseURL: baseURL)
        return try await client.fetch(request: request, type)
    }
}
