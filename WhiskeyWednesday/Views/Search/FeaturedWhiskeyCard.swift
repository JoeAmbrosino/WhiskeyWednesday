import SwiftUI

struct FeaturedWhiskeyCard: View {
    let featured: FeaturedWhiskey
    /// Called with the whiskey name when the user taps the card to search
    var onSearch: (String) -> Void = { _ in }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header band
            HStack(spacing: 6) {
                Image(systemName: "star.fill")
                    .font(.caption2)
                    .foregroundColor(.black.opacity(0.7))
                Text("Featured Whiskey")
                    .font(.caption.bold())
                    .foregroundColor(.black.opacity(0.7))
                Spacer()
                Text(featured.isCurrentWeek ? "This Week" : featured.dateLabel)
                    .font(.caption2)
                    .foregroundColor(.black.opacity(0.6))
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(AppTheme.accentGradient)

            // Body
            VStack(alignment: .leading, spacing: 8) {
                Button {
                    onSearch(featured.scotchName)
                } label: {
                    Text(featured.scotchName)
                        .font(.headline.bold())
                        .foregroundColor(AppTheme.accent)
                        .multilineTextAlignment(.leading)
                        .underline()
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .buttonStyle(.plain)

                if let notes = featured.notes, !notes.isEmpty {
                    Text(notes)
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                        .lineLimit(3)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
            .padding(14)
        }
        .background(AppTheme.cardBackground)
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(AppTheme.accent.opacity(0.5), lineWidth: 1.5)
        )
    }
}
// MARK: - Placeholder for loading state

struct FeaturedWhiskeyPlaceholder: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Header band
            HStack(spacing: 6) {
                Image(systemName: "star.fill")
                    .font(.caption2)
                    .foregroundColor(.black.opacity(0.7))
                Text("Featured Whiskey")
                    .font(.caption.bold())
                    .foregroundColor(.black.opacity(0.7))
                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(AppTheme.accentGradient)

            // Body with shimmer effect
            VStack(alignment: .leading, spacing: 6) {
                // Placeholder for title
                RoundedRectangle(cornerRadius: 4)
                    .fill(AppTheme.textSecondary.opacity(0.2))
                    .frame(height: 18)
                    .frame(maxWidth: 200)
                
                // Placeholder for notes (3 lines)
                RoundedRectangle(cornerRadius: 4)
                    .fill(AppTheme.textSecondary.opacity(0.15))
                    .frame(height: 12)
                    .frame(maxWidth: .infinity)
                
                RoundedRectangle(cornerRadius: 4)
                    .fill(AppTheme.textSecondary.opacity(0.15))
                    .frame(height: 12)
                    .frame(maxWidth: .infinity)
                
                RoundedRectangle(cornerRadius: 4)
                    .fill(AppTheme.textSecondary.opacity(0.15))
                    .frame(height: 12)
                    .frame(maxWidth: 180)
            }
            .padding(14)
        }
        .background(AppTheme.cardBackground)
        .cornerRadius(14)
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(AppTheme.accent.opacity(0.3), lineWidth: 1.5)
        )
        .opacity(0.6)
    }
}

