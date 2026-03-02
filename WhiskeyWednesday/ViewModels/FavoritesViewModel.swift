import SwiftUI
import SwiftData

@MainActor
final class FavoritesViewModel: ObservableObject {

    func isFavorite(_ reviewId: String, in favorites: [FavoriteScotch]) -> Bool {
        favorites.contains { $0.scotchId == reviewId }
    }

    func toggle(_ review: ScotchReview, context: ModelContext, favorites: [FavoriteScotch]) {
        if let existing = favorites.first(where: { $0.scotchId == review.id }) {
            context.delete(existing)
        } else {
            context.insert(FavoriteScotch(from: review))
        }
    }
}
