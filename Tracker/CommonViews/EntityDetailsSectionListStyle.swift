//
//  EntityDetailsSectionListStyle.swift
//  Tracker
//
//  Created by Philip Zakharov on 24.05.2026.
//

import SwiftUI

struct DetailItem: Identifiable {
    let title: String
    let value: String

    var id: String { title }
}

struct EntityDetailsSectionListStyle: View {
    let items: [DetailItem]

    var body: some View {
        VStack(alignment: .leading) {
            VStack {
                ForEach(items) { item in
                    HStack(alignment: .firstTextBaseline) {
                        Text(item.title)
                            .foregroundStyle(.gray)
                        
                        Spacer()
                        
                        Text(item.value)
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.trailing)
                    }
                }
            }
            .padding(16)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

#Preview(traits: .sizeThatFitsLayout) {
    let mocks = [
        DetailItem(title: "Release", value: "March 14, 2028"),
        DetailItem(title: "Runtime", value: "2h 11m"),
        DetailItem(title: "Status", value: "Released"),
        DetailItem(title: "Original Title", value: "Silent Horizon")
    ]
    
    EntityDetailsSectionListStyle(items: mocks)
}
