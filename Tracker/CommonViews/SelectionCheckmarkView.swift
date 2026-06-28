//
//  SelectionCheckmarkView.swift
//  Tracker
//
//  Created by Philip Zakharov on 17.05.2026.
//

import SwiftUI

struct SelectionCheckmarkView: View {
    let isSelected: Bool

    var body: some View {
        Image(systemName: "checkmark")
            .fontWeight(.medium)
    }
}

#Preview(traits: .sizeThatFitsLayout) {
    SelectionCheckmarkView(isSelected: true)
}
