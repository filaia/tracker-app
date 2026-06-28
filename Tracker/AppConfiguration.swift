//
//  AppConfiguration.swift
//  Tracker
//
//  Created by Philip Zakharov on 27.06.2026.
//

import Foundation

struct AppConfiguration {
    let workerBaseURL: URL
    let workerAppKey: String

    static let current: AppConfiguration = {
        #if DEV
        return .development
        #else
        return .production
        #endif
    }()

    static let development = AppConfiguration(
        workerBaseURL: workerURL("https://tracker-dev.philip8u-78f.workers.dev"),
        workerAppKey: "trckr_7Nf92kLmQx4vB8pZrT6sYw3EaHcD"
    )

    static let production = AppConfiguration(
        workerBaseURL: workerURL("https://tracker.philip8u-78f.workers.dev"),
        workerAppKey: "trckr_7Nf92kLmQx4vB8pZrT6sYw3EaHcD"
    )
}

private extension AppConfiguration {
    static func workerURL(_ string: String) -> URL {
        guard let url = URL(string: string) else {
            preconditionFailure("Invalid Worker URL: \(string)")
        }

        return url
    }
}
