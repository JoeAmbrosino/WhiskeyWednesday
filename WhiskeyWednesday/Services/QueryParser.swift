import Foundation

struct QueryParser {

    /// Parse a natural language query into structured search components.
    /// Mirrors the Python parser in main.py:245-323.
    static func parse(_ query: String) -> ParsedQuery {
        var result = ParsedQuery()
        let queryLower = query.lowercased().trimmingCharacters(in: .whitespaces)

        // Pattern 1: Quoted exact name match - "Highland Park"
        let quotedPattern = #""([^"]+)""#
        let quotedMatches = regexCaptures(quotedPattern, in: query)
        for match in quotedMatches {
            result.mustClauses.append(["match_phrase": ["name": match]])
            result.parsedTerms.append("Exact: \"\(match)\"")
        }

        // Pattern 2: Price under - "under 50", "below 50", "less than 50"
        let underPattern = #"(?:under|below|less\s+than|cheaper\s+than|max)\s+(\d+(?:\.\d+)?)"#
        let underMatches = regexCaptures(underPattern, in: queryLower)
        for price in underMatches {
            if let val = Double(price) {
                result.priceFilters.append((.max, val))
                result.parsedTerms.append("Price under \(price)")
            }
        }

        // Pattern 3: Price over - "over 100", "above 100", "more than 100"
        let overPattern = #"(?:over|above|more\s+than|min(?:imum)?)\s+(\d+(?:\.\d+)?)"#
        let overMatches = regexCaptures(overPattern, in: queryLower)
        for price in overMatches {
            if let val = Double(price) {
                result.priceFilters.append((.min, val))
                result.parsedTerms.append("Price over \(price)")
            }
        }

        // Pattern 4: Price range - "between 30 and 60"
        let betweenPattern = #"between\s+(\d+(?:\.\d+)?)\s+and\s+(\d+(?:\.\d+)?)"#
        if let regex = try? NSRegularExpression(pattern: betweenPattern, options: .caseInsensitive) {
            let nsRange = NSRange(queryLower.startIndex..., in: queryLower)
            let matches = regex.matches(in: queryLower, range: nsRange)
            for match in matches {
                if match.numberOfRanges == 3,
                   let lowRange = Range(match.range(at: 1), in: queryLower),
                   let highRange = Range(match.range(at: 2), in: queryLower),
                   let low = Double(String(queryLower[lowRange])),
                   let high = Double(String(queryLower[highRange])) {
                    result.priceFilters.append((.min, low))
                    result.priceFilters.append((.max, high))
                    result.parsedTerms.append("Price \(queryLower[lowRange])-\(queryLower[highRange])")
                }
            }
        }

        // Pattern 5: Currency codes
        let currencyMap: [String: String] = [
            "gbp": "£", "pounds": "£", "pound": "£",
            "usd": "$", "dollars": "$", "dollar": "$",
            "eur": "€", "euros": "€", "euro": "€",
            "cad": "CA$", "aud": "AU$", "jpy": "¥", "chf": "CHF",
        ]
        let currencyPattern = #"\b(GBP|USD|EUR|CAD|AUD|JPY|CHF|SEK|NOK|DKK|pounds?|dollars?|euros?)\b"#
        let currencyMatches = regexCaptures(currencyPattern, in: query, caseInsensitive: true)
        for curr in currencyMatches {
            let symbol = currencyMap[curr.lowercased()] ?? curr.uppercased()
            result.mustClauses.append(["match": ["currency": symbol]])
            result.parsedTerms.append("Currency: \(symbol)")
        }

        // Pattern 6: Category keywords
        let categoryKeywords: [(String, WhiskeyCategory)] = [
            ("bourbon", .bourbon), ("scotch", .scotch), ("irish", .irish),
            ("rye", .rye), ("japanese", .japanese), ("canadian", .canadian),
            ("tennessee", .tennessee)
        ]
        let categoryNames = categoryKeywords.map { $0.0 }.joined(separator: "|")
        let categoryPattern = #"\b("# + categoryNames + #")\b"#
        let categoryMatches = regexCaptures(categoryPattern, in: queryLower)
        if let firstMatch = categoryMatches.first,
           let matched = categoryKeywords.first(where: { $0.0 == firstMatch }) {
            result.categoryFilter = matched.1
            result.shouldClauses.append([
                "multi_match": [
                    "query": firstMatch,
                    "fields": ["name^3", "description^2"],
                    "type": "best_fields"
                ] as [String: Any]
            ])
            result.parsedTerms.append("Category: \(matched.1.displayName)")
        }

        // Build remaining text by stripping matched tokens
        var remaining = query
        remaining = regexReplace(quotedPattern, in: remaining, with: "")
        remaining = regexReplace(underPattern, in: remaining, with: "", caseInsensitive: true)
        remaining = regexReplace(overPattern, in: remaining, with: "", caseInsensitive: true)
        remaining = regexReplace(betweenPattern, in: remaining, with: "", caseInsensitive: true)
        remaining = regexReplace(currencyPattern, in: remaining, with: "", caseInsensitive: true)
        remaining = regexReplace(categoryPattern, in: remaining, with: "", caseInsensitive: true)
        remaining = regexReplace(
            #"\b(and|or|the|a|an|in|with|for)\b"#,
            in: remaining, with: " ", caseInsensitive: true
        )
        remaining = remaining
            .split(separator: " ")
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespaces)

        if !remaining.isEmpty {
            result.shouldClauses.append([
                "multi_match": [
                    "query": remaining,
                    "fields": ["name^3", "description^2", "currency"],
                    "type": "best_fields",
                    "fuzziness": "AUTO"
                ] as [String: Any]
            ])
            result.parsedTerms.append("Text: \(remaining)")
        }

        result.remainingText = remaining

        if result.parsedTerms.isEmpty {
            result.parsedTerms = ["general text search"]
        }

        return result
    }

    // MARK: - Regex Helpers

    /// Extract first capture group from all matches
    private static func regexCaptures(
        _ pattern: String,
        in text: String,
        caseInsensitive: Bool = false
    ) -> [String] {
        let options: NSRegularExpression.Options = caseInsensitive ? .caseInsensitive : []
        guard let regex = try? NSRegularExpression(pattern: pattern, options: options) else {
            return []
        }
        let nsRange = NSRange(text.startIndex..., in: text)
        return regex.matches(in: text, range: nsRange).compactMap { match in
            guard match.numberOfRanges > 1,
                  let range = Range(match.range(at: 1), in: text) else { return nil }
            return String(text[range])
        }
    }

    /// Replace all regex matches in text
    private static func regexReplace(
        _ pattern: String,
        in text: String,
        with replacement: String,
        caseInsensitive: Bool = false
    ) -> String {
        let options: NSRegularExpression.Options = caseInsensitive ? .caseInsensitive : []
        guard let regex = try? NSRegularExpression(pattern: pattern, options: options) else {
            return text
        }
        let nsRange = NSRange(text.startIndex..., in: text)
        return regex.stringByReplacingMatches(in: text, range: nsRange, withTemplate: replacement)
    }
}
