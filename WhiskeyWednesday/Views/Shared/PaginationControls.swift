import SwiftUI

struct PaginationControls: View {
    let currentPage: Int
    let totalPages: Int
    let hasPrevious: Bool
    let hasNext: Bool
    let onPrevious: () -> Void
    let onNext: () -> Void

    var body: some View {
        HStack(spacing: 16) {
            Button {
                onPrevious()
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                    Text("Previous")
                }
                .font(.subheadline.weight(.medium))
                .foregroundColor(hasPrevious ? AppTheme.accent : AppTheme.textSecondary.opacity(0.4))
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(AppTheme.cardBackground)
                .cornerRadius(8)
            }
            .disabled(!hasPrevious)

            Text("Page \(currentPage + 1) of \(totalPages)")
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)

            Button {
                onNext()
            } label: {
                HStack(spacing: 4) {
                    Text("Next")
                    Image(systemName: "chevron.right")
                }
                .font(.subheadline.weight(.medium))
                .foregroundColor(hasNext ? AppTheme.accent : AppTheme.textSecondary.opacity(0.4))
                .padding(.horizontal, 16)
                .padding(.vertical, 10)
                .background(AppTheme.cardBackground)
                .cornerRadius(8)
            }
            .disabled(!hasNext)
        }
    }
}
