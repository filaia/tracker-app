//
//  NetworkingManager.swift
//  Tracker
//
//  Created by Philip Zakharov on 18.05.2026.
//

import Foundation
import Playgrounds

protocol NetworkingServiceProtocol {
    func searchMulti(query: String, page: Int) async throws -> TMDBSearchResponse
    func fetchPopularMovies(page: Int) async throws -> TMDBDiscoveryResponse
    func fetchPopularTVs(page: Int) async throws -> TMDBDiscoveryResponse
    func fetchTrendingAll(window: TrendingWindow, page: Int) async throws -> TMDBTrendingAllResponse
    func discoverMovies(genreIDs: [Int], page: Int, watchProviderID: Int?, watchRegion: String) async throws -> TMDBDiscoveryResponse
    func discoverTVs(genreIDs: [Int], page: Int, watchProviderID: Int?, watchRegion: String) async throws -> TMDBDiscoveryResponse
    func fetchMovieDetails(id: Int) async throws -> TMDBMovieDetailsResponse
    func fetchMovieReleaseDates(id: Int) async throws -> TMDBMovieReleaseDatesResponse
    func fetchSeriesDetails(id: Int) async throws -> TMDBSeriesDetailsResponse
    func fetchSeriesSeasonDetails(seriesId: Int, seasonNumber: Int) async throws -> TMDBSeriesSeasonsDetailsResponse
    func fetchPersonDetails(id: Int) async throws -> TMDBPersonDetailsResponse
}

@Observable
final class NetworkingManager {
    let service: NetworkingServiceProtocol
    
    init(service: NetworkingServiceProtocol) {
        self.service = service
    }
    
    @discardableResult
    func searchMulti(query: String, page: Int) async throws -> TMDBSearchResponse {
        try await service.searchMulti(query: query, page: page)
    }

    @discardableResult
    func fetchPopularMovies(page: Int) async throws -> TMDBDiscoveryResponse {
        try await service.fetchPopularMovies(page: page)
    }

    @discardableResult
    func fetchPopularTVs(page: Int) async throws -> TMDBDiscoveryResponse {
        try await service.fetchPopularTVs(page: page)
    }
    
    @discardableResult
    func fetchTrendingAll(window: TrendingWindow, page: Int) async throws -> TMDBTrendingAllResponse {
        try await service.fetchTrendingAll(window: window, page: page)
    }

    @discardableResult
    func discoverMovies(
        genreIDs: [Int],
        page: Int,
        watchProviderID: Int? = nil,
        watchRegion: String = "US"
    ) async throws -> TMDBDiscoveryResponse {
        try await service.discoverMovies(
            genreIDs: genreIDs,
            page: page,
            watchProviderID: watchProviderID,
            watchRegion: watchRegion
        )
    }

    @discardableResult
    func discoverTVs(
        genreIDs: [Int],
        page: Int,
        watchProviderID: Int? = nil,
        watchRegion: String = "US"
    ) async throws -> TMDBDiscoveryResponse {
        try await service.discoverTVs(
            genreIDs: genreIDs,
            page: page,
            watchProviderID: watchProviderID,
            watchRegion: watchRegion
        )
    }
    
    func fetchMovieDetails(id: Int) async throws -> TMDBMovieDetailsResponse {
        try await service.fetchMovieDetails(id: id)
    }

    func fetchMovieReleaseDates(id: Int) async throws -> TMDBMovieReleaseDatesResponse {
        try await service.fetchMovieReleaseDates(id: id)
    }

    func fetchSeriesDetails(id: Int) async throws -> TMDBSeriesDetailsResponse {
        try await service.fetchSeriesDetails(id: id)
    }

    func fetchSeriesSeasonDetails(seriesId: Int, seasonNumber: Int) async throws -> TMDBSeriesSeasonsDetailsResponse {
        try await service.fetchSeriesSeasonDetails(seriesId: seriesId, seasonNumber: seasonNumber)
    }

    func fetchPersonDetails(id: Int) async throws -> TMDBPersonDetailsResponse {
        try await service.fetchPersonDetails(id: id)
    }
}

#Playground("Server data") {
    let networkingManager = NetworkingManager(service: TMDBNetworkingService())
//    try await networkingManager.searchMulti(query: "Harry Potter", page: 1)
//    try await networkingManager.fetchPopularMovies(page: 1)
//    try await networkingManager.fetchPopularTVs(page: 1)
    try await networkingManager.fetchTrendingAll(window: .week, page: 1)
}
