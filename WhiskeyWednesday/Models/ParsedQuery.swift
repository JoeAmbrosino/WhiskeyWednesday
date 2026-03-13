import Foundation

struct ParsedQuery {
    var mustClauses: [[String: Any]] = []
    var shouldClauses: [[String: Any]] = []
    var parsedTerms: [String] = []
    var priceFilters: [(type: PriceFilterType, value: Double)] = []
    var categoryFilter: WhiskeyCategory?
    var remainingText: String = ""

    enum PriceFilterType {
        case min
        case max
    }

    var hasPriceFilters: Bool {
        !priceFilters.isEmpty
    }
}
