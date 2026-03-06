import SwiftUI
import SwiftData

@main
struct WhiskeyWednesdayApp: App {
    @StateObject private var authManager = AuthenticationManager()
    @StateObject private var favoritesVM = FavoritesViewModel()
    
    var body: some Scene {
        WindowGroup {
            if authManager.isAuthenticated {
                ContentView()
                    .environmentObject(authManager)
                    .environmentObject(favoritesVM)
            } else {
                LoginView()
                    .environmentObject(authManager)
                    .environmentObject(favoritesVM)
            }
        }
        .modelContainer(for: [User.self])
    }
}
