import SwiftUI

struct SearchResultsList: View {
    let results: [ScotchReview]
    let favorites: [String: FavoriteScotch]
    let onToggleFavorite: (ScotchReview) -> Void
    let onEditNotes: (FavoriteScotch) -> Void

    var body: some View {
        if results.isEmpty {
            EmptyView()
        } else {
            LazyVStack(spacing: 12) {
                ForEach(results) { review in
                    NavigationLink(value: review) {
                        SearchResultCard(
                            review: review,
                            favorite: favorites[review.id],
                            onToggleFavorite: { onToggleFavorite(review) },
                            onEditNotes: onEditNotes
                        )
                        .equatable()
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
