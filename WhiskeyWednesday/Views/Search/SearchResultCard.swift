import SwiftUI

struct SearchResultCard: View, Equatable {
    nonisolated static func == (lhs: SearchResultCard, rhs: SearchResultCard) -> Bool {
        lhs.review.id == rhs.review.id && lhs.isFavorite == rhs.isFavorite
    }
    let review: ScotchReview
    let isFavorite: Bool
    let onToggleFavorite: () -> Void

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
