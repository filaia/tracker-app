//
//  View+OnTriggerLoadAt.swift
//  Tracker
//
//  Created by Philip Zakharov on 18.05.2026.
//

import SwiftUI

extension View {
    func onTriggerLoadAt(triggerDistance: CGFloat,
                         of transform: @escaping () -> Void) -> some View {
        self
            .onScrollGeometryChange(for: Bool.self, of: { geometry in
                // Maximum possible scroll offset
                let maxOffset = geometry.contentSize.height - geometry.containerSize.height
                
                // Current vertical scroll position
                let currentOffset = geometry.contentOffset.y
                
                // Check if user is near the bottom
                return currentOffset >= maxOffset - triggerDistance
            }, action: { wasNearBottom, isNearBottom in
                Task {
                    // Only fires when the bool changes
                    if isNearBottom && !wasNearBottom {
                        transform()
                    }
                }
            }
        )
    }

}
