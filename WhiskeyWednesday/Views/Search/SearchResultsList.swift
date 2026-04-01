import SwiftUI

struct SearchResultsList: View {
    let results: [ScotchReview]
    let favoriteIds: Set<String>
    let onToggleFavorite: (ScotchReview) -> Void

    var body: some View {
        if results.isEmpty {
            EmptyView()
        } else {
            LazyVStack(spacing: 12) {
                ForEach(results) { review in
                    NavigationLink(value: review) {
                        SearchResultCard(
                            review: review,
                            isFavorite: favoriteIds.contains(review.id),
                            onToggleFavorite: { onToggleFavorite(review) }
                        )
                        .equatable()
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
