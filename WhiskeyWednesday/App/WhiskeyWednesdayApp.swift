import SwiftUI
import SwiftData

@main
struct WhiskeyWednesdayApp: App {
    @StateObject private var authManager = AuthenticationManager()
    @StateObject private var favoritesVM = FavoritesViewModel()
    @StateObject private var featuredVM = FeaturedWhiskeyViewModel()

    var body: some Scene {
        WindowGroup {
            if authManager.isAuthenticated {
                ContentView()
                    .environmentObject(authManager)
                    .environmentObject(favoritesVM)
                    .environmentObject(featuredVM)
            } else {
                LoginView()
                    .environmentObject(authManager)
                    .environmentObject(favoritesVM)
                    .environmentObject(featuredVM)
            }
        }
        .modelContainer(for: [User.self])
    }
}
