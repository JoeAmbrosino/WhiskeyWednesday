import SwiftUI
import SwiftData

struct SearchResultsList: View {
    let results: [ScotchReview]
    let favorites: [FavoriteScotch]
    let modelContext: ModelContext
    @StateObject private var favVM = FavoritesViewModel()

    var body: some View {
        if results.isEmpty {
            EmptyView()
        } else {
            LazyVStack(spacing: 12) {
                ForEach(results) { review in
                    NavigationLink(value: review) {
                        SearchResultCard(
                            review: review,
                            isFavorite: favVM.isFavorite(review.id, in: favorites),
                            onToggleFavorite: {
                                favVM.toggle(review, context: modelContext, favorites: favorites)
                            }
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
