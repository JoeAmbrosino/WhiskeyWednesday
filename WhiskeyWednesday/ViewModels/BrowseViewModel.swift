import SwiftUI

@MainActor
final class BrowseViewModel: ObservableObject {
    @Published var names: [String] = []
    @Published var filterText: String = ""
    @Published var selectedCategory: WhiskeyCategory?
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var selectedDetail: [ScotchReview]?
    @Published var isLoadingDetail: Bool = false
    @Published var relatedStandard: WhiskeyStandard?

    private let client = ElasticSearchClient.shared
    private var nameCategories: [String: WhiskeyCategory] = [:]

    var filteredNames: [String] {
        var result = names
        if !filterText.isEmpty {
            result = result.filter { $0.localizedCaseInsensitiveContains(filterText) }
        }
        if let category = selectedCategory {
            result = result.filter { nameCategories[$0] == category }
        }
        return result
    }

    func category(for name: String) -> WhiskeyCategory {
        nameCategories[name] ?? .scotch
    }

    func loadNames() async {
        isLoading = true
        errorMessage = nil
        do {
            let entries = try await client.allNames()
            names = entries.map { $0.name }
            nameCategories = [:]
            for entry in entries {
                let cat = entry.category.flatMap { WhiskeyCategory(rawValue: $0) }
                    ?? WhiskeyCategory.classify(name: entry.name)
                nameCategories[entry.name] = cat
            }
        } catch {
            errorMessage = error.localizedDescription
            names = []
            nameCategories = [:]
        }
        isLoading = false
    }

    func loadDetail(name: String) async {
        isLoadingDetail = true
        relatedStandard = nil
        do {
            let response = try await client.details(name: name)
            let reviews = response.hits.hits.map { hit -> ScotchReview in
                let src = hit._source
                let priceRaw = src.price?.stringValue ?? src.Price?.stringValue
                let category = src.category.flatMap { WhiskeyCategory(rawValue: $0) }
                    ?? WhiskeyCategory.classify(name: src.name ?? name, description: src.description ?? "")
                return ScotchReview(
                    id: hit._id,
                    name: src.name ?? name,
                    description: src.description ?? "No description",
                    price: priceRaw,
                    currency: src.currency,
                    score: nil,
                    category: category,
                    standardId: src.standardId
                )
            }
            selectedDetail = reviews
            if let standardId = reviews.first?.standardId {
                relatedStandard = try? await client.fetchStandard(id: standardId)
            }
        } catch {
            selectedDetail = []
        }
        isLoadingDetail = false
    }
}
