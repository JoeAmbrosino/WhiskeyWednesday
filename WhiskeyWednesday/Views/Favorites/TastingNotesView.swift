import SwiftUI

/// The note preview and button shown wherever a whiskey's heart is filled in, as on the website.
struct TastingNotesSection: View {
    let favorite: FavoriteScotch
    let onEdit: (FavoriteScotch) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if favorite.hasNotes, let notes = favorite.tastingNotes {
                Text(notes)
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textPrimary)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
                    .padding(.leading, 10)
                    .overlay(alignment: .leading) {
                        Rectangle().fill(AppTheme.accent).frame(width: 2)
                    }
            }
            Button {
                onEdit(favorite)
            } label: {
                Text(favorite.hasNotes ? "Edit Notes" : "Tasting Notes")
                    .font(.caption)
                    .foregroundColor(AppTheme.accent)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .overlay(RoundedRectangle(cornerRadius: 6).stroke(AppTheme.accent, lineWidth: 1))
                    .contentShape(Rectangle())
            }
            .buttonStyle(.borderless)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct TastingNotesEditor: View {
    let favorite: FavoriteScotch
    @EnvironmentObject var favoritesVM: FavoritesViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var text: String
    @State private var isSaving = false
    @State private var errorMessage: String?
    @FocusState private var isFocused: Bool

    /// The website's limit
    private static let maxLength = 2000

    init(favorite: FavoriteScotch) {
        self.favorite = favorite
        _text = State(initialValue: favorite.tastingNotes ?? "")
    }

    private var length: Int { text.unicodeScalars.count }

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 12) {
                Text(favorite.name)
                    .font(.headline)
                    .foregroundColor(AppTheme.accent)

                TextEditor(text: $text)
                    .focused($isFocused)
                    .scrollContentBackground(.hidden)
                    .foregroundColor(AppTheme.textPrimary)
                    .padding(8)
                    .background(AppTheme.inputBackground)
                    .overlay(alignment: .topLeading) {
                        if text.isEmpty {
                            Text("Nose, palate, finish...")
                                .foregroundColor(AppTheme.textSecondary.opacity(0.6))
                                .padding(.horizontal, 13)
                                .padding(.vertical, 16)
                                .allowsHitTesting(false)
                        }
                    }
                    .cornerRadius(8)
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(AppTheme.border, lineWidth: 1))
                    .accessibilityLabel("Tasting notes")

                HStack {
                    if let errorMessage {
                        Text(errorMessage).foregroundColor(AppTheme.accentRed)
                    }
                    Spacer()
                    Text("\(length) / \(Self.maxLength)")
                        .foregroundColor(length > Self.maxLength ? AppTheme.accentRed : AppTheme.textSecondary)
                }
                .font(.caption)
            }
            .padding()
            .background(AppTheme.background.ignoresSafeArea())
            .navigationTitle("Tasting Notes")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(isSaving ? "Saving..." : "Save") { save() }
                        .disabled(isSaving || length > Self.maxLength)
                }
            }
        }
        .tint(AppTheme.accent)
        .preferredColorScheme(.dark)
        .interactiveDismissDisabled(isSaving || text != (favorite.tastingNotes ?? ""))
        .onAppear { isFocused = true }
    }

    private func save() {
        isSaving = true
        errorMessage = nil
        Task {
            do {
                try await favoritesVM.saveNotes(text, for: favorite)
                dismiss()
            } catch {
                errorMessage = "Couldn't save. \(error.localizedDescription)"
            }
            isSaving = false
        }
    }
}
