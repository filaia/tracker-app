//
//  TMDBDateParser.swift
//  Tracker
//
//  Created by Philip Zakharov on 31.05.2026.
//

import Foundation

struct TMDBDateParser {
    private static let calendar = Calendar(identifier: .gregorian)

    func date(from value: String?) -> Date? {
        guard let value = normalized(value) else {
            return nil
        }

        var components = DateComponents()
        components.calendar = Self.calendar
        components.timeZone = TimeZone(secondsFromGMT: 0)

        let parts = value.split(separator: "-").compactMap { Int(String($0)) }
        guard parts.count == 3 else {
            return nil
        }

        components.year = parts[0]
        components.month = parts[1]
        components.day = parts[2]

        return components.date
    }

    private func normalized(_ value: String?) -> String? {
        let trimmedValue = value?.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmedValue?.isEmpty == false ? trimmedValue : nil
    }
}
