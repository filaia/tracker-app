//
//  MockTMDBNetworkingService.swift
//  Tracker
//
//  Created by Philip Zakharov on 18.05.2026.
//

import Foundation
import Playgrounds

final class MockTMDBNetworkingService: NetworkingServiceProtocol {
    enum Scenario {
        case success
        case failure(APIError)
        case loading
    }

    let scenario: Scenario
    
    init(scenario: Scenario = .success) {
        self.scenario = scenario
    }
    
    func searchMulti(query: String, page: Int) async throws -> TMDBSearchResponse {
        try response(TMDBSearchResponse.example)
    }

    func fetchPopularMovies(page: Int) async throws -> TMDBDiscoveryResponse {
        try response(TMDBDiscoveryResponse.example)
    }

    func fetchPopularTVs(page: Int) async throws -> TMDBDiscoveryResponse {
        try response(TMDBDiscoveryResponse.example)
    }
    
    func fetchTrendingAll(window: TrendingWindow, page: Int) async throws -> TMDBTrendingAllResponse {
        try response(TMDBTrendingAllResponse.example)
    }

    func discoverMovies(genreIDs: [Int], page: Int, watchProviderID: Int?, watchRegion: String) async throws -> TMDBDiscoveryResponse {
        try response(TMDBDiscoveryResponse.example)
    }

    func discoverTVs(genreIDs: [Int], page: Int, watchProviderID: Int?, watchRegion: String) async throws -> TMDBDiscoveryResponse {
        try response(TMDBDiscoveryResponse.example)
    }
    
    func fetchMovieDetails(id: Int) async throws -> TMDBMovieDetailsResponse {
        switch scenario {
        case .success:
            return TMDBMovieDetailsResponse.example
        case .failure(let error):
            throw error
        case .loading:
            return await withUnsafeContinuation { _ in }
        }
    }

    func fetchMovieReleaseDates(id: Int) async throws -> TMDBMovieReleaseDatesResponse {
        switch scenario {
        case .success:
            return TMDBMovieReleaseDatesResponse.example
        case .failure(let error):
            throw error
        case .loading:
            return await withUnsafeContinuation { _ in }
        }
    }

    func fetchSeriesDetails(id: Int) async throws -> TMDBSeriesDetailsResponse {
        switch scenario {
        case .success:
            return TMDBSeriesDetailsResponse.example
        case .failure(let error):
            throw error
        case .loading:
            return await withUnsafeContinuation { _ in }
        }
    }

    func fetchSeriesSeasonDetails(seriesId: Int, seasonNumber: Int) async throws -> TMDBSeriesSeasonsDetailsResponse {
        switch scenario {
        case .success:
            return TMDBSeriesSeasonsDetailsResponse.example
        case .failure(let error):
            throw error
        case .loading:
            return await withUnsafeContinuation { _ in }
        }
    }

    func fetchPersonDetails(id: Int) async throws -> TMDBPersonDetailsResponse {
        switch scenario {
        case .success:
            return TMDBPersonDetailsResponse.example
        case .failure(let error):
            throw error
        case .loading:
            return await withUnsafeContinuation { _ in }
        }
    }
}

private extension MockTMDBNetworkingService {
    func response<Response>(_ response: Response) throws -> Response {
        switch scenario {
        case .success, .loading:
            return response
        case .failure(let error):
            throw error
        }
    }
}

#Playground("Mock data - happy path") {
    let networkingManager = NetworkingManager(service: MockTMDBNetworkingService())
    try await networkingManager.searchMulti(query: "Harry Potter", page: 1)
    try await networkingManager.fetchPopularMovies(page: 1)
    try await networkingManager.fetchPopularTVs(page: 1)
    try await networkingManager.fetchTrendingAll(window: .week, page: 1)
}

#Playground("Mock data - error path") {
    let networkingManager = NetworkingManager(service: MockTMDBNetworkingService(scenario: .failure(.invalidResponse)))
    try await networkingManager.searchMulti(query: "Harry Potter", page: 1)
    try await networkingManager.fetchPopularMovies(page: 1)
    try await networkingManager.fetchPopularTVs(page: 1)
    try await networkingManager.fetchTrendingAll(window: .week, page: 1)
}
