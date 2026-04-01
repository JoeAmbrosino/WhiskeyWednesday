import SwiftUI

@MainActor
final class SearchViewModel: ObservableObject {
    @Published var query: String = ""
    @Published var results: [ScotchReview] = []
    @Published var parsedTerms: [String] = []
    @Published var totalResults: Int = 0
    @Published var currentPage: Int = 0
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var reviewCount: Int = 0

    let pageSize = 20
    let hintChips = [
        "smoky", "under 50", "fruity sweet",
        "USD over 100", "between 30 and 60", "\"Highland Park\"",
        "bourbon", "japanese", "irish"
    ]

    private let client = ElasticSearchClient.shared

    func loadReviewCount() async {
        guard reviewCount == 0 else { return }   // only fetch once
        reviewCount = (try? await client.count()) ?? 0
    }

    func clearResults() {
        query = ""
        results = []
        totalResults = 0
        parsedTerms = []
        errorMessage = nil
    }

    func search(resetPage: Bool = true) async {
        guard !query.trimmingCharacters(in: .whitespaces).isEmpty else { return }
        if resetPage { currentPage = 0 }

        isLoading = true
        errorMessage = nil

        let parsed = QueryParser.parse(query)
        parsedTerms = parsed.parsedTerms
        let esQuery = QueryBuilder.build(from: parsed)
        let fromOffset = currentPage * pageSize
        let body = QueryBuilder.buildRequestBody(
            query: esQuery,
            size: pageSize,
            from: fromOffset,
            hasPriceFilters: parsed.hasPriceFilters
        )

        do {
            let response = try await client.search(body: body)

            var reviews = response.hits.hits.map { hit -> ScotchReview in
                let src = hit._source
                let priceRaw = src.price?.stringValue ?? src.Price?.stringValue
                let category = src.category.flatMap { WhiskeyCategory(rawValue: $0) }
                    ?? WhiskeyCategory.classify(name: src.name ?? "", description: src.description ?? "")
                return ScotchReview(
                    id: hit._id,
                    name: src.name ?? "Unknown",
                    description: src.description ?? "No description",
                    price: priceRaw,
                    currency: src.currency,
                    score: hit._score,
                    category: category,
                    standardId: src.standardId,
                    nameHighlight: hit.highlight?.name?.first,
                    descriptionHighlight: hit.highlight?.description?.first
                )
            }

            // Apply price filters client-side (price is keyword field in ES)
            if parsed.hasPriceFilters {
                reviews = reviews.filter { review in
                    guard let num = review.priceNumeric else { return false }
                    for filter in parsed.priceFilters {
                        switch filter.type {
                        case .max: if num > filter.value { return false }
                        case .min: if num < filter.value { return false }
                        }
                    }
                    return true
                }
                totalResults = reviews.count
                let start = fromOffset
                let end = min(start + pageSize, reviews.count)
                reviews = start < reviews.count ? Array(reviews[start..<end]) : []
            } else {
                totalResults = response.hits.total.value
            }

            results = reviews
        } catch {
            errorMessage = error.localizedDescription
            results = []
            totalResults = 0
        }

        isLoading = false
    }

    func nextPage() async {
        currentPage += 1
        await search(resetPage: false)
    }

    func previousPage() async {
        guard currentPage > 0 else { return }
        currentPage -= 1
        await search(resetPage: false)
    }

    var totalPages: Int {
        max(1, Int(ceil(Double(totalResults) / Double(pageSize))))
    }

    var hasNextPage: Bool {
        currentPage < totalPages - 1
    }

    var hasPreviousPage: Bool {
        currentPage > 0
    }
}
