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
}
