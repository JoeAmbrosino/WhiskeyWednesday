import SwiftUI

struct SearchResultsList: View {
    let results: [ScotchReview]
    @EnvironmentObject var favoritesVM: FavoritesViewModel
    @EnvironmentObject var authManager: AuthenticationManager

    var body: some View {
        if results.isEmpty {
            EmptyView()
        } else {
            LazyVStack(spacing: 12) {
                ForEach(results) { review in
                    NavigationLink(value: review) {
                        SearchResultCard(
                            review: review,
                            isFavorite: favoritesVM.isFavorite(review.id),
                            onToggleFavorite: {
                                guard let user = authManager.currentUser else { return }
                                Task {
                                    await favoritesVM.toggle(review, userUUID: user.id.uuidString)
                                }
                            }
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }
}
