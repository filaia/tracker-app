//
//  MoneyFormatter.swift
//  Tracker
//
//  Created by Philip Zakharov on 30.05.2026.
//

import Foundation

struct MoneyFormatter {
    let currencyCode: String

    init(currencyCode: String = "USD") {
        self.currencyCode = currencyCode
    }

    func string(for amount: Int?) -> String? {
        guard let amount, amount > 0 else { return nil }
        return amount.formatted(.currency(code: currencyCode).precision(.fractionLength(0)))
    }

    func abbreviatedString(for amount: Int?) -> String? {
        guard let amount, amount > 0 else { return nil }

        let value = Double(amount)
        let suffix: String
        let divisor: Double

        switch value {
        case 1_000_000_000...:
            suffix = "B"
            divisor = 1_000_000_000
        case 1_000_000...:
            suffix = "M"
            divisor = 1_000_000
        default:
            return string(for: amount)
        }

        let abbreviatedValue = value / divisor
        let maximumFractionDigits = abbreviatedValue.rounded() == abbreviatedValue ? 0 : 1
        let number = abbreviatedValue.formatted(
            .number.precision(.fractionLength(0...maximumFractionDigits))
        )
        return "$\(number)\(suffix)"
    }
}
