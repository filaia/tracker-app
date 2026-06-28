//
//  TabBarView.swift
//  Tracker
//
//  Created by Philip Zakharov on 17.05.2026.
//

import SwiftUI

struct TabBarView: View {
    var body: some View {
        TabView {
            Tab("Home", systemImage: "house") {
                NavigationStack {
                    HomeScreen()
                }
            }
            
            Tab("Explore", systemImage: "safari") {
                NavigationStack {
                    ExploreScreen()
                }
            }
            
            Tab("Profile", systemImage: "person") {
                NavigationStack {
                    ProfileScreen()
                }
            }
        }
    }
}

#Preview {
    TabBarView()
        .environment(NetworkingManager(service: MockTMDBNetworkingService()))
        .environment(SQLiteTrackingRepository(database: TrackingDatabase.previewDatabase()))
}
