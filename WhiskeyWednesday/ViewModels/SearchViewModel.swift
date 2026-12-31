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

    private let client = WhiskeyAPIClient.shared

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

        do {
            let found = try await client.search(
                query: query,
                size: pageSize,
                from: currentPage * pageSize
            )
            results = found.reviews
            totalResults = found.total
            parsedTerms = found.parsedTerms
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
