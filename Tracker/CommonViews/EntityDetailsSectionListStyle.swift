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

    var id: String { "\(title)-\(value)" }
}

struct DetailSection: Identifiable {
    let title: String?
    let items: [DetailItem]

    init(title: String? = nil, items: [DetailItem]) {
        self.title = title
        self.items = items
    }

    var id: String {
        title ?? items.map(\.id).joined(separator: "-")
    }
}

struct EntityDetailsSectionListStyle: View {
    let sections: [DetailSection]

    init(items: [DetailItem]) {
        sections = [DetailSection(items: items)]
    }

    init(sections: [DetailSection]) {
        self.sections = sections.filter { !$0.items.isEmpty }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 24) {
            ForEach(sections) { section in
                VStack(alignment: .leading, spacing: 0) {
                    if let title = section.title {
                        Text(title)
                            .font(.headline)
                            .padding(.bottom, 8)
                    }

                    ForEach(section.items) { item in
                        detailRow(item)

                        if item.id != section.items.last?.id {
                            Divider()
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .safeAreaPadding(.horizontal)
    }

    @ViewBuilder
    private func detailRow(_ item: DetailItem) -> some View {
        if item.title.isEmpty {
            Text(item.value)
                .foregroundStyle(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 10)
        } else {
            HStack(alignment: .firstTextBaseline, spacing: 16) {
                Text(item.title)
                    .foregroundStyle(.secondary)

                Spacer(minLength: 12)

                Text(item.value)
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.trailing)
            }
            .padding(.vertical, 10)
        }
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
