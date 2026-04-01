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
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Button {
                        onSearch(featured.scotchName)
                    } label: {
                        Text(featured.scotchName)
                            .font(.headline.bold())
                            .foregroundColor(AppTheme.accent)
                            .multilineTextAlignment(.leading)
                            .underline()
                    }
                    .buttonStyle(.plain)

                    if let notes = featured.notes, !notes.isEmpty {
                        Text(notes)
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                            .lineLimit(2)
                    }
                }

                Spacer()

                Button {
                    onSearch(featured.scotchName)
                } label: {
                    VStack(spacing: 4) {
                        Image(systemName: "wineglass.fill")
                            .font(.title2)
                            .foregroundStyle(AppTheme.accentGradient)
                        Text("Search")
                            .font(.caption2.bold())
                            .foregroundColor(AppTheme.accent)
                    }
                }
                .buttonStyle(.plain)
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
