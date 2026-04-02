import SwiftUI

@MainActor
final class FeaturedWhiskeyViewModel: ObservableObject {
    @Published var current: FeaturedWhiskey?
    @Published var history: [FeaturedWhiskey] = []
    @Published var isLoading = false
    @Published var isSaving = false
    @Published var errorMessage: String?
    @Published var successMessage: String?

    private let client = ElasticSearchClient.shared

    func loadCurrent() async {
        guard current == nil else { return }    // only fetch once per session
        // Don't set isLoading - let placeholder show instead
        do {
            current = try await client.fetchCurrentFeatured()
        } catch {
            // Silently fail - the placeholder will remain visible
            // We don't want to block the UI with error messages
            print("Failed to load featured whiskey: \(error)")
        }
    }

    func loadHistory() async {
        history = (try? await client.fetchFeaturedHistory()) ?? []
    }

    func setFeatured(name: String, setBy: String, notes: String?) async {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        isSaving = true
        errorMessage = nil
        successMessage = nil
        do {
            try await client.setFeaturedWhiskey(name: trimmed, setBy: setBy, notes: notes)
            // Reload so the card updates immediately
            current = try await client.fetchCurrentFeatured()
            history = (try? await client.fetchFeaturedHistory()) ?? []
            successMessage = "\"\(trimmed)\" is now featured."
        } catch {
            errorMessage = "Failed to save: \(error.localizedDescription)"
        }
        isSaving = false
    }

    func updateFeatured(id: String, name: String, setBy: String, notes: String?, featuredDate: Date) async {
        let trimmed = name.trimmingCharacters(in: .whitespaces)
        guard !trimmed.isEmpty else { return }
        isSaving = true
        errorMessage = nil
        successMessage = nil
        do {
            try await client.updateFeaturedWhiskey(id: id, name: trimmed, setBy: setBy, notes: notes, featuredDate: featuredDate)
            // Reload so the card updates immediately
            current = try await client.fetchCurrentFeatured()
            history = (try? await client.fetchFeaturedHistory()) ?? []
            successMessage = "\"\(trimmed)\" has been updated."
        } catch {
            errorMessage = "Failed to update: \(error.localizedDescription)"
        }
        isSaving = false
    }
}
