//
//  MovieAvailabilityPreference.swift
//  Tracker
//
//  Created by Philip Zakharov on 07.07.2026.
//

import Foundation

enum MovieAvailabilityPreference: String, CaseIterable, Identifiable {
    case theatrical
    case digital

    var id: String { rawValue }

    var title: String {
        switch self {
        case .theatrical:
            "Theatrical Release"
        case .digital:
            "Digital Release"
        }
    }

    static var current: MovieAvailabilityPreference {
        MovieAvailabilityPreference(
            rawValue: UserDefaults.standard.string(forKey: storageKey) ?? ""
        ) ?? .theatrical
    }

    static let storageKey = "movieAvailabilityPreference"
}
