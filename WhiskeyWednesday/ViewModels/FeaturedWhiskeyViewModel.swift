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
        isLoading = true
        current = try? await client.fetchCurrentFeatured()
        isLoading = false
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
}
