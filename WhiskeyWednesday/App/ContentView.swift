import SwiftUI

struct ContentView: View {
    @EnvironmentObject var authManager: AuthenticationManager
    @EnvironmentObject var favoritesVM: FavoritesViewModel
    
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
                StandardsView()
            }
            .tabItem {
                Label("Standards", systemImage: "book.pages")
            }

            NavigationStack {
                FavoritesView()
            }
            .tabItem {
                Label("Favorites", systemImage: "heart.fill")
            }
            
            NavigationStack {
                ProfileView()
            }
            .tabItem {
                Label("Profile", systemImage: "person.fill")
            }
        }
        .tint(AppTheme.accent)
        .preferredColorScheme(.dark)
        .task {
            if let user = authManager.currentUser {
                await favoritesVM.loadFavorites(userUUID: user.id.uuidString)
            }
        }
    }
}
