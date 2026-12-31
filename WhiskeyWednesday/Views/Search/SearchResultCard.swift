import SwiftUI

struct SearchResultCard: View, Equatable {
    nonisolated static func == (lhs: SearchResultCard, rhs: SearchResultCard) -> Bool {
        lhs.review.id == rhs.review.id
            && lhs.favorite?.id == rhs.favorite?.id
            && lhs.favorite?.tastingNotes == rhs.favorite?.tastingNotes
    }
    let review: ScotchReview
    let favorite: FavoriteScotch?
    let onToggleFavorite: () -> Void
    let onEditNotes: (FavoriteScotch) -> Void

    private var isFavorite: Bool { favorite != nil }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .top) {
                if let highlight = review.nameHighlight {
                    Text(highlight.highlightedAttributedString)
                        .font(.headline)
                } else {
                    Text(review.name)
                        .font(.headline)
                        .foregroundColor(AppTheme.accent)
                }

                Spacer()

                Text(review.priceDisplay)
                    .font(.headline)
                    .foregroundColor(AppTheme.priceGreen)
            }

            if let category = review.category {
                HStack(spacing: 4) {
                    Image(systemName: category.icon)
                        .font(.caption2)
                    Text(category.displayName)
                        .font(.caption)
                }
                .foregroundColor(category.color)
            }

            if let highlight = review.descriptionHighlight {
                Text(highlight.highlightedAttributedString)
                    .font(.subheadline)
                    .lineLimit(4)
            } else {
                Text(review.description)
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
                    .lineLimit(4)
            }

            if let favorite {
                TastingNotesSection(favorite: favorite, onEdit: onEditNotes)
            }

            HStack {
                if let score = review.score {
                    Text(String(format: "Score: %.1f", score))
                        .font(.caption2)
                        .foregroundColor(AppTheme.textSecondary.opacity(0.6))
                }

                Spacer()

                Button {
                    onToggleFavorite()
                } label: {
                    Image(systemName: isFavorite ? "heart.fill" : "heart")
                        .font(.title3)
                        .foregroundColor(isFavorite ? AppTheme.accentRed : AppTheme.textSecondary)
                }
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
