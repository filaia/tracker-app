//
//  HapticButton.swift
//  Tracker
//
//  Created by Philip Zakharov on 24.06.2026.
//

import SwiftUI

struct HapticButton<Label: View>: View {
    private let role: ButtonRole?
    private let action: () -> Void
    private let label: () -> Label

    @State private var feedbackTrigger = false

    init(
        role: ButtonRole? = nil,
        action: @escaping () -> Void,
        @ViewBuilder label: @escaping () -> Label
    ) {
        self.role = role
        self.action = action
        self.label = label
    }

    var body: some View {
        Button(role: role) {
            feedbackTrigger.toggle()
            action()
        } label: {
            label()
        }
        .sensoryFeedback(.selection, trigger: feedbackTrigger)
    }
}
