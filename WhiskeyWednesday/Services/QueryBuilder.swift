import Foundation

struct QueryBuilder {

    /// Build an Elasticsearch bool query from a ParsedQuery
    static func build(from parsed: ParsedQuery) -> [String: Any] {
        var boolQuery: [String: Any] = [:]

        if !parsed.mustClauses.isEmpty {
            boolQuery["must"] = parsed.mustClauses
        }
        if !parsed.shouldClauses.isEmpty {
            boolQuery["should"] = parsed.shouldClauses
            boolQuery["minimum_should_match"] = parsed.mustClauses.isEmpty ? 1 : 0
        }

        if boolQuery.isEmpty {
            return ["match_all": [String: String]()]
        }
        return ["bool": boolQuery]
    }

    /// Build the complete ES request body with query, size, from, and highlight
    static func buildRequestBody(
        query: [String: Any],
        size: Int,
        from: Int,
        hasPriceFilters: Bool
    ) -> [String: Any] {
        let fetchSize = hasPriceFilters ? min(max(size * 10, 500), 2000) : min(size, 100)
        let fetchFrom = hasPriceFilters ? 0 : from

        return [
            "size": fetchSize,
            "from": fetchFrom,
            "query": query,
            "highlight": [
                "fields": [
                    "name": [String: Any](),
                    "description": [
                        "fragment_size": 150,
                        "number_of_fragments": 2
                    ] as [String: Any]
                ] as [String: Any],
                "pre_tags": ["<mark>"],
                "post_tags": ["</mark>"]
            ] as [String: Any]
        ]
    }
}
