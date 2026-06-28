//
//  APIClient.swift
//  Tracker
//
//  Created by Philip Zakharov on 18.05.2026.
//

import Foundation

struct APIClient {
    @concurrent
    func fetch<Response: Decodable & Sendable>(request: URLRequest, _ type: Response.Type) async throws -> Response {
        let data: Data
        let response: URLResponse
        
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch let error as URLError where error.code == .cancelled {
            throw APIError.taskCancellation
        } catch is CancellationError {
            throw APIError.taskCancellation
        } catch {
            throw APIError.networkError(error)
        }
        
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }
        
        guard (200...299).contains(httpResponse.statusCode) else {
            let serverError = try? await makeDecoder().decode(ServerError.self, from: data)

            if httpResponse.statusCode == 429 {
                throw APIError.rateLimited(statusMessage: serverError?.statusMessage)
            }

            throw APIError.requestFailed(
                statusCode: httpResponse.statusCode,
                statusMessage: serverError?.statusMessage
            )
        }
        
        return try await makeDecoder().decode(type, from: data)
    }

    private func makeDecoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        return decoder
    }
}
