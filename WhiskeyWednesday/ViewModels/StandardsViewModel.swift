import SwiftUI

@MainActor
final class StandardsViewModel: ObservableObject {
    @Published var standardsBySource: [String: [WhiskeyStandard]] = [:]
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let client = ElasticSearchClient.shared

    func loadStandards() async {
        guard standardsBySource.isEmpty else { return }
        isLoading = true
        errorMessage = nil
        do {
            let all = try await client.fetchStandards()
            var grouped: [String: [WhiskeyStandard]] = [:]
            for standard in all {
                grouped[standard.source, default: []].append(standard)
            }
            standardsBySource = grouped
        } catch {
            errorMessage = "Failed to load standards: \(error.localizedDescription)"
        }
        isLoading = false
    }

    func standards(for sourceId: String) -> [WhiskeyStandard] {
        standardsBySource[sourceId] ?? []
    }
}
