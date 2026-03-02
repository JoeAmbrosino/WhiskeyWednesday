import SwiftUI

struct ParsedTermsView: View {
    let terms: [String]

    var body: some View {
        HStack(spacing: 6) {
            Text("Interpreted as:")
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)

            ForEach(terms, id: \.self) { term in
                Text(term)
                    .font(.caption2)
                    .foregroundColor(AppTheme.linkBlue)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(AppTheme.linkBlue.opacity(0.15))
                    .cornerRadius(10)
            }

            Spacer()
        }
    }
}
