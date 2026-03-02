import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            NavigationStack {
                SearchView()
            }
            .tabItem {
                Label("Search", systemImage: "magnifyingglass")
            }

            NavigationStack {
                BrowseView()
            }
            .tabItem {
                Label("Browse", systemImage: "list.bullet")
            }

            NavigationStack {
                FavoritesView()
            }
            .tabItem {
                Label("Favorites", systemImage: "heart.fill")
            }
        }
        .tint(AppTheme.accent)
        .preferredColorScheme(.dark)
    }
}
