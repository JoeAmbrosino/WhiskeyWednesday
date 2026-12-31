import SwiftUI

struct FavoritesView: View {
    @EnvironmentObject var authManager: AuthenticationManager
    @EnvironmentObject var favoritesVM: FavoritesViewModel

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()

            if favoritesVM.favorites.isEmpty {
                VStack(spacing: 16) {
                    Image(systemName: "heart")
                        .font(.system(size: 48))
                        .foregroundColor(AppTheme.textSecondary.opacity(0.4))
                    Text("No favorites yet")
                        .font(.headline)
                        .foregroundColor(AppTheme.textSecondary)
                    Text("Tap the heart icon on any scotch to save it here")
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textSecondary.opacity(0.6))
                        .multilineTextAlignment(.center)
                }
                .padding()
            } else {
                List {
                    ForEach(favoritesVM.favorites) { fav in
                        NavigationLink(value: fav.name) {
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(fav.name)
                                        .font(.headline)
                                        .foregroundColor(AppTheme.accent)

                                    Spacer()

                                    Text(fav.priceDisplay)
                                        .font(.subheadline.bold())
                                        .foregroundColor(AppTheme.priceGreen)
                                }

                                if let categoryStr = fav.category,
                                   let category = WhiskeyCategory(label: categoryStr) {
                                    HStack(spacing: 4) {
                                        Image(systemName: category.icon)
                                            .font(.caption2)
                                        Text(category.displayName)
                                            .font(.caption)
                                    }
                                    .foregroundColor(category.color)
                                }

                                Text(fav.descriptionText)
                                    .font(.caption)
                                    .foregroundColor(AppTheme.textSecondary)
                                    .lineLimit(2)

                                TastingNotesSection(favorite: fav) { favoritesVM.editingNotes = $0 }

                                Text("Saved \(fav.dateAdded, format: .dateTime.month().day().year())")
                                    .font(.caption2)
                                    .foregroundColor(AppTheme.textSecondary.opacity(0.5))
                            }
                            .padding(.vertical, 4)
                        }
                        .listRowBackground(AppTheme.cardBackground)
                    }
                    .onDelete { indexSet in
                        guard let user = authManager.currentUser else { return }
                        Task {
                            await favoritesVM.removeFavorite(at: indexSet, userUUID: user.id.uuidString)
                        }
                    }
                }
                .listStyle(.plain)
                .scrollContentBackground(.hidden)
            }
        }
        .navigationTitle("Favorites")
        .navigationBarTitleDisplayMode(.large)
        .navigationDestination(for: String.self) { name in
            ScotchDetailView(scotchName: name)
        }
        .refreshable {
            if let user = authManager.currentUser {
                await favoritesVM.loadFavorites(userUUID: user.id.uuidString)
            }
        }
    }
}
