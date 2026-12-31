import SwiftUI

struct ScotchDetailView: View {
    let scotchName: String
    @StateObject private var viewModel = BrowseViewModel()
    @EnvironmentObject var authManager: AuthenticationManager
    @EnvironmentObject var favoritesVM: FavoritesViewModel

    var body: some View {
        ZStack {
            AppTheme.background.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 20) {
                    if viewModel.isLoadingDetail {
                        LoadingView(message: "Loading details...")
                    } else if let reviews = viewModel.selectedDetail {
                        if reviews.isEmpty {
                            VStack(spacing: 12) {
                                Image(systemName: "wineglass")
                                    .font(.system(size: 48))
                                    .foregroundColor(AppTheme.textSecondary.opacity(0.5))
                                Text("No reviews found")
                                    .font(.headline)
                                    .foregroundColor(AppTheme.textSecondary)
                            }
                            .padding(.vertical, 60)
                        } else {
                            // MARK: Header
                            VStack(spacing: 10) {
                                Text(scotchName)
                                    .font(.title2.bold())
                                    .foregroundColor(AppTheme.accent)
                                    .multilineTextAlignment(.center)

                                if let category = reviews.first?.category {
                                    HStack(spacing: 5) {
                                        Image(systemName: category.icon)
                                            .font(.caption)
                                        Text(category.displayName)
                                            .font(.subheadline.weight(.medium))
                                    }
                                    .foregroundColor(category.color)
                                }

                                Text("\(reviews.count) review\(reviews.count == 1 ? "" : "s")")
                                    .font(.caption)
                                    .foregroundColor(AppTheme.textSecondary)
                            }
                            .padding(.top, 8)

                            // MARK: Standard Info Card
                            if let standard = viewModel.relatedStandard {
                                StandardInfoCard(standard: standard)
                            }

                            // MARK: Review Cards
                            ForEach(reviews) { review in
                                ReviewDetailCard(
                                    review: review,
                                    favorite: favoritesVM.favorite(for: review.id),
                                    onToggle: {
                                        guard let user = authManager.currentUser else { return }
                                        Task { await favoritesVM.toggle(review, userUUID: user.id.uuidString) }
                                    },
                                    onEditNotes: { favoritesVM.editingNotes = $0 }
                                )
                            }
                        }
                    }
                }
                .padding()
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await viewModel.loadDetail(name: scotchName)
        }
    }
}

// MARK: - Standard Info Card

private struct StandardInfoCard: View {
    let standard: WhiskeyStandard

    private var source: WhiskeyStandardSource? {
        WhiskeyStandardSource.all.first { $0.sourceId == standard.source }
    }

    var body: some View {
        let accentColor = source?.color ?? AppTheme.accent

        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Text(source?.flag ?? "📋")
                    .font(.title3)
                VStack(alignment: .leading, spacing: 2) {
                    Text(standard.categoryName)
                        .font(.caption.bold())
                        .foregroundColor(accentColor)
                    Text(source?.legalFramework ?? standard.source)
                        .font(.caption2)
                        .foregroundColor(AppTheme.textSecondary)
                }
                Spacer()
                if let gi = standard.giStatus, gi.contains("Protected") {
                    Text("GI Protected")
                        .font(.caption2.bold())
                        .foregroundColor(.white)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 3)
                        .background(accentColor)
                        .cornerRadius(4)
                }
            }

            if let definition = standard.definition {
                Text(definition)
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
                    .lineLimit(3)
            }
        }
        .padding(12)
        .background(AppTheme.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(accentColor.opacity(0.4), lineWidth: 1)
        )
    }
}

// MARK: - Individual Review Card

private struct ReviewDetailCard: View {
    let review: ScotchReview
    let favorite: FavoriteScotch?
    let onToggle: () -> Void
    let onEditNotes: (FavoriteScotch) -> Void

    private var isFavorite: Bool { favorite != nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Price, score and favorite
            HStack(alignment: .center) {
                Text(review.priceDisplay)
                    .font(.title3.bold())
                    .foregroundColor(AppTheme.priceGreen)

                if let score = review.score {
                    Spacer()
                    HStack(spacing: 4) {
                        Image(systemName: "star.fill")
                            .font(.caption)
                            .foregroundColor(AppTheme.accent)
                        Text(String(format: "%.0f pts", score))
                            .font(.subheadline.bold())
                            .foregroundColor(AppTheme.accent)
                    }
                }

                Spacer()

                Button(action: onToggle) {
                    Image(systemName: isFavorite ? "heart.fill" : "heart")
                        .font(.title3)
                        .foregroundColor(isFavorite ? AppTheme.accentRed : AppTheme.textSecondary)
                }
            }

            Text(review.description)
                .font(.body)
                .foregroundColor(AppTheme.textPrimary)
                .lineSpacing(4)

            if let favorite {
                TastingNotesSection(favorite: favorite, onEdit: onEditNotes)
            }
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppTheme.border, lineWidth: 1)
        )
    }
}
