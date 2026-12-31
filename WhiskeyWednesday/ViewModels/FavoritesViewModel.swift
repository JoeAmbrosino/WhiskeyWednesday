import SwiftUI

@MainActor
final class FavoritesViewModel: ObservableObject {
    @Published var favorites: [FavoriteScotch] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var pendingRemoval: FavoriteScotch?
    @Published var editingNotes: FavoriteScotch?

    private let client: WhiskeyAPIClient

    init(client: WhiskeyAPIClient = .shared) {
        self.client = client
    }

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

    func favorite(for scotchId: String) -> FavoriteScotch? {
        favorites.first { $0.scotchId == scotchId }
    }

    func saveNotes(_ notes: String, for favorite: FavoriteScotch) async throws {
        let saved = try await client.saveNotes(notes, userUUID: favorite.userUUID, scotchId: favorite.scotchId)
        if let index = favorites.firstIndex(where: { $0.id == favorite.id }) {
            favorites[index].tastingNotes = saved
        }
    }

    func toggle(_ review: ScotchReview, userUUID: String) async {
        if let saved = favorites.first(where: { $0.scotchId == review.id }) {
            await remove(saved)
        } else {
            let newFavorite = FavoriteScotch(from: review, userUUID: userUUID)
            favorites.insert(newFavorite, at: 0)
            do {
                try await client.addFavorite(newFavorite, userUUID: userUUID)
            } catch {
                favorites.removeAll { $0.scotchId == review.id }
                errorMessage = "Failed to add favorite: \(error.localizedDescription)"
            }
        }
    }

    func removeFavorite(at offsets: IndexSet, userUUID: String) async {
        for favorite in offsets.map({ favorites[$0] }) {
            await remove(favorite)
        }
    }

    /// Removing a favorite deletes its tasting notes, so ask first when it has some.
    func remove(_ favorite: FavoriteScotch, confirmed: Bool = false) async {
        if favorite.hasNotes && !confirmed {
            pendingRemoval = favorite
            return
        }
        guard let index = favorites.firstIndex(where: { $0.id == favorite.id }) else { return }
        favorites.remove(at: index)
        do {
            try await client.removeFavorite(userUUID: favorite.userUUID, scotchId: favorite.scotchId)
        } catch {
            favorites.insert(favorite, at: min(index, favorites.count))
            errorMessage = "Failed to remove favorite: \(error.localizedDescription)"
        }
    }
}
