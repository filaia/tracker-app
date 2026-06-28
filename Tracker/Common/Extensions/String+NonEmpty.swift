//
//  String+NonEmpty.swift
//  Tracker
//
//  Created by Philip Zakharov on 30.05.2026.
//

extension Optional where Wrapped == String {
    var nonEmptyValue: String? {
        guard let value = self, !value.isEmpty else { return nil }
        return value
    }
}
