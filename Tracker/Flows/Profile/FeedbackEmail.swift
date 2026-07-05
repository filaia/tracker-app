//
//  FeedbackEmail.swift
//  Tracker
//
//  Created by Philip Zakharov on 20.06.2026.
//

import Foundation

enum FeedbackEmail {
    static let recipient = "philip8u+seenbox@gmail.com"

    static func makeURL(metadata: FeedbackMetadata = .current) -> URL? {
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = recipient
        components.queryItems = [
            URLQueryItem(name: "subject", value: "Seenbox Feedback"),
            URLQueryItem(name: "body", value: body(metadata: metadata))
        ]
        return components.url
    }

    private static func body(metadata: FeedbackMetadata) -> String {
        """

        
        ------
        iOS: \(metadata.systemVersion)
        App: \(metadata.appVersion) (\(metadata.buildNumber))
        Locale: \(metadata.localeIdentifier)
        """
    }
}

struct FeedbackMetadata {
    let systemVersion: String
    let appVersion: String
    let buildNumber: String
    let localeIdentifier: String

    static var current: Self {
        FeedbackMetadata(
            systemVersion: OperatingSystem.currentVersion,
            appVersion: Bundle.main.infoDictionaryValue(forKey: "CFBundleShortVersionString"),
            buildNumber: Bundle.main.infoDictionaryValue(forKey: "CFBundleVersion"),
            localeIdentifier: Locale.current.identifier
        )
    }
}

private enum OperatingSystem {
    static var currentVersion: String {
        let version = ProcessInfo.processInfo.operatingSystemVersion
        let components = [version.majorVersion, version.minorVersion, version.patchVersion]
        let visibleComponents = version.patchVersion == 0 ? components.dropLast() : components[...]
        return visibleComponents.map(String.init).joined(separator: ".")
    }
}

private extension Bundle {
    func infoDictionaryValue(forKey key: String) -> String {
        object(forInfoDictionaryKey: key) as? String ?? "Unknown"
    }
}
