import SwiftUI
import SwiftData

@main
struct WhiskeyWednesdayApp: App {
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(for: FavoriteScotch.self)
    }
}
