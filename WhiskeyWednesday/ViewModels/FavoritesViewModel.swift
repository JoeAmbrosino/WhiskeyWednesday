import SwiftUI

@MainActor
final class FavoritesViewModel: ObservableObject {
    @Published var favorites: [FavoriteScotch] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let client = ElasticSearchClient.shared

    var count: Int { favorites.count }

    func loadFavorites(userUUID: String) async {
        isLoading = true
        errorMessage = nil
        do {
            favorites = try await client.fetchFavorites(userUUID: userUUID)
        } catch {
            errorMessage = "Failed to load favorites: \(error.localizedDescription)"
        }
        isLoading = false
    }

    func isFavorite(_ scotchId: String) -> Bool {
        favorites.contains { $0.scotchId == scotchId }
    }

    func toggle(_ review: ScotchReview, userUUID: String) async {
        if let index = favorites.firstIndex(where: { $0.scotchId == review.id }) {
            let removed = favorites.remove(at: index)
            do {
                try await client.removeFavorite(userUUID: userUUID, scotchId: review.id)
            } catch {
                favorites.insert(removed, at: min(index, favorites.count))
                errorMessage = "Failed to remove favorite: \(error.localizedDescription)"
            }
        } else {
            let newFavorite = FavoriteScotch(from: review, userUUID: userUUID)
            favorites.insert(newFavorite, at: 0)
            do {
                try await client.addFavorite(userUUID: userUUID, review: review)
            } catch {
                favorites.removeAll { $0.scotchId == review.id }
                errorMessage = "Failed to add favorite: \(error.localizedDescription)"
            }
        }
    }

    func removeFavorite(at offsets: IndexSet, userUUID: String) async {
        for index in offsets {
            let fav = favorites[index]
            favorites.remove(at: index)
            do {
                try await client.removeFavorite(userUUID: userUUID, scotchId: fav.scotchId)
            } catch {
                favorites.insert(fav, at: min(index, favorites.count))
                errorMessage = "Failed to delete favorite: \(error.localizedDescription)"
            }
        }
    }
}
