import SwiftUI
import SwiftData

struct FavoritesView: View {
    @Query(sort: \FavoriteScotch.dateAdded, order: .reverse) private var favorites: [FavoriteScotch]
    @Environment(\.modelContext) private var modelContext

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()

            if favorites.isEmpty {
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
                    ForEach(favorites) { fav in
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

                                Text(fav.descriptionText)
                                    .font(.caption)
                                    .foregroundColor(AppTheme.textSecondary)
                                    .lineLimit(2)

                                Text("Saved \(fav.dateAdded, format: .dateTime.month().day().year())")
                                    .font(.caption2)
                                    .foregroundColor(AppTheme.textSecondary.opacity(0.5))
                            }
                            .padding(.vertical, 4)
                        }
                        .listRowBackground(AppTheme.cardBackground)
                    }
                    .onDelete { indexSet in
                        for index in indexSet {
                            modelContext.delete(favorites[index])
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
    }
}
