import SwiftUI

@MainActor
final class BrowseViewModel: ObservableObject {
    @Published var names: [String] = []
    @Published var filterText: String = ""
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var selectedDetail: [ScotchReview]?
    @Published var isLoadingDetail: Bool = false

    private let client = ElasticSearchClient.shared

    var filteredNames: [String] {
        guard !filterText.isEmpty else { return names }
        return names.filter { $0.localizedCaseInsensitiveContains(filterText) }
    }

    func loadNames() async {
        isLoading = true
        errorMessage = nil
        do {
            names = try await client.allNames()
        } catch {
            errorMessage = error.localizedDescription
            names = []
        }
        isLoading = false
    }

    func loadDetail(name: String) async {
        isLoadingDetail = true
        do {
            let response = try await client.details(name: name)
            selectedDetail = response.hits.hits.map { hit in
                let src = hit._source
                let priceRaw = src.price?.stringValue ?? src.Price?.stringValue
                return ScotchReview(
                    id: hit._id,
                    name: src.name ?? name,
                    description: src.description ?? "No description",
                    price: priceRaw,
                    currency: src.currency,
                    score: nil
                )
            }
        } catch {
            selectedDetail = []
        }
        isLoadingDetail = false
    }
}
