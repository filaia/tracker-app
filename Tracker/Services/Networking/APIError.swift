//
//  APIError.swift
//  Tracker
//
//  Created by Philip Zakharov on 18.05.2026.
//

import Foundation

enum APIError: Error, LocalizedError {
    case invalidResponse
    case requestFailed(statusCode: Int, statusMessage: String?)
    case rateLimited(statusMessage: String?)
    case networkError(Error)
    case taskCancellation
    case invalidURL
    
    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            "The server returned an invalid response."
        case let .requestFailed(statusCode, statusMessage):
            if let statusMessage, !statusMessage.isEmpty {
                "Request failed with status code \(statusCode): \(statusMessage)"
            } else {
                "Request failed with status code \(statusCode)."
            }
        case let .rateLimited(statusMessage):
            statusMessage.flatMap { $0.isEmpty ? nil : $0 } ?? "Too many requests. Please try again later."
        case let .networkError(error):
            error.localizedDescription
        case .taskCancellation:
            "The request was cancelled."
        case .invalidURL:
            "The URL is invalid."
        }
    }
}

// Check Default Actor Isolation; MainAcotor -> nonisolated
nonisolated struct ServerError: Decodable, Sendable {
    let statusMessage: String
}
