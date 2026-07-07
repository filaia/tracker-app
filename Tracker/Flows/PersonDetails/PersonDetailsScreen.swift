//
//  PersonDetailsScreen.swift
//  Tracker
//
//  Created by Philip Zakharov on 24.05.2026.
//

import SwiftUI

struct PersonDetailsScreen: View {
    @Environment(NetworkingManager.self) private var networking

    let personId: Int
    @State private var state: PersonDetailsViewState = .loading

    var body: some View {
        let person = state.person ?? redactedPerson

        VStack {
            if state.isFailed {
                VStack(spacing: 12) {
                    Text("Unable to load person details")
                        .font(.headline)

                    Button("Try Again") {
                        Task {
                            await fetchPersonDetails()
                        }
                    }
                    .buttonStyle(.borderedProminent)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView {
                    EntityHeaderView(imageUrl: person.headerImageURL) {
                        VStack(spacing: 8) {
                            Text(person.name)
                                .textSelection(.enabled)
                                .font(.largeTitle.weight(.bold))
                                .foregroundStyle(.white)

                            if let knownForDepartment = person.knownForDepartment {
                                Text(knownForDepartment)
                                    .font(.title3.weight(.medium))
                                    .foregroundStyle(.white.opacity(0.9))
                            }

                            if !person.heroMetadata.isEmpty {
                                Text(person.heroMetadata)
                                    .font(.subheadline.weight(.medium))
                                    .foregroundStyle(.white.opacity(0.8))
                            }
                        }
                    }
                    .multilineTextAlignment(.center)
                    
                    if let biography = person.biography {
                        Text(biography)
                            .textSelection(.enabled)
                            .font(.body)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .safeAreaPadding()
                        
                        Divider()
                    }
                    
                    if !person.knownFor.isEmpty {
                        HeaderView(title: "Known For") {
                            ScrollView(.horizontal, showsIndicators: false) {
                                LazyHStack(alignment: .top, spacing: 16) {
                                    ForEach(person.knownFor) { item in
                                        knownForCard(item: item)
                                    }
                                }
                            }
                        }
                        .safeAreaPadding(.horizontal)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                .ignoresSafeArea(edges: .top)
                .redacted(reason: state.isLoading ? .placeholder : [])
                .allowsHitTesting(!state.isLoading)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await fetchPersonDetailsIfNeeded()
        }
    }
}

private extension PersonDetailsScreen {
    var redactedPerson: PersonDetails {
        PersonDetails(
            id: 0,
            name: "Person Name",
            knownForDepartment: "Known For Department",
            biography: "Biography placeholder text that spans multiple words and lines.",
            heroMetadata: "1964-09-02 • Beirut, Lebanon",
            headerImageURL: nil,
            knownFor: []
        )
    }

    func fetchPersonDetailsIfNeeded() async {
        guard state.isLoading else {
            return
        }

        await fetchPersonDetails()
    }

    func fetchPersonDetails() async {
        state = .loading

        do {
            let response = try await networking.fetchPersonDetails(id: personId)
            state = .loaded(PersonDetailsMapper().map(response))
        } catch {
            state = .failed
        }
    }

    @ViewBuilder
    func knownForCard(item: PersonKnownForCredit) -> some View {
        switch item.mediaType {
        case .movie:
            NavigationLink {
                MovieDetailsScreen(movieId: item.id)
            } label: {
                knownForCardContent(item)
            }
            .buttonStyle(.plain)
        case .tv:
            NavigationLink {
                SeriesDetailsScreen(seriesId: item.id)
            } label: {
                knownForCardContent(item)
            }
            .buttonStyle(.plain)
        case .person, .unknown:
            EmptyView()
        case .none:
            EmptyView()
        }
    }

    func knownForCardContent(_ item: PersonKnownForCredit) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            EntityRow(url: item.imageURL, title: item.title)
                .frame(width: 120, height: 180)

            Text(item.title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
                .lineLimit(2)

            if let subtitle = item.subtitle {
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
        }
        .frame(width: 120, alignment: .leading)
    }
}

private enum PersonDetailsViewState {
    case loading
    case loaded(PersonDetails)
    case failed

    var person: PersonDetails? {
        guard case .loaded(let person) = self else {
            return nil
        }

        return person
    }

    var isLoading: Bool {
        guard case .loading = self else {
            return false
        }

        return true
    }

    var isFailed: Bool {
        guard case .failed = self else {
            return false
        }

        return true
    }
}

#Preview("Loaded") {
    PersonDetailsScreen(personId: TMDBPersonDetailsResponse.example.id)
        .environment(NetworkingManager(service: MockTMDBNetworkingService()))
}

#Preview("Loading") {
    PersonDetailsScreen(personId: TMDBPersonDetailsResponse.example.id)
        .environment(NetworkingManager(service: MockTMDBNetworkingService(scenario: .loading)))
}

#Preview("Failed") {
    PersonDetailsScreen(personId: TMDBPersonDetailsResponse.example.id)
        .environment(NetworkingManager(service: MockTMDBNetworkingService(scenario: .failure(.invalidResponse))))
}
