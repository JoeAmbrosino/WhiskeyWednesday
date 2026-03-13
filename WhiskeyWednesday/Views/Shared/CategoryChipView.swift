import SwiftUI

struct CategoryChipView: View {
    let category: WhiskeyCategory
    let isSelected: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            HStack(spacing: 4) {
                Image(systemName: category.icon)
                    .font(.caption2)
                Text(category.displayName)
                    .font(.caption)
                    .fontWeight(isSelected ? .semibold : .regular)
            }
            .foregroundColor(isSelected ? .white : category.color)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(isSelected ? category.color : category.color.opacity(0.15))
            .cornerRadius(16)
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(category.color.opacity(isSelected ? 0 : 0.4), lineWidth: 1)
            )
        }
    }
}
