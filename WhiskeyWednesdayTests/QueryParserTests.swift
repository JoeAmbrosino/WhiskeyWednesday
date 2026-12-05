import XCTest
@testable import WhiskeyWednesday

final class QueryParserTests: XCTestCase {

    func testExactMatch() {
        let parsed = QueryParser.parse("\"Highland Park\"")
        XCTAssertEqual(parsed.mustClauses.count, 1)
        XCTAssertTrue(parsed.parsedTerms.contains("Exact: \"Highland Park\""))
        XCTAssertTrue(parsed.remainingText.isEmpty)
    }

    func testPriceUnder() {
        let parsed = QueryParser.parse("under 50")
        XCTAssertEqual(parsed.priceFilters.count, 1)
        XCTAssertEqual(parsed.priceFilters[0].type, .max)
        XCTAssertEqual(parsed.priceFilters[0].value, 50.0)
        XCTAssertTrue(parsed.parsedTerms.contains("Price under 50"))
    }

    func testPriceOver() {
        let parsed = QueryParser.parse("over 100")
        XCTAssertEqual(parsed.priceFilters.count, 1)
        XCTAssertEqual(parsed.priceFilters[0].type, .min)
        XCTAssertEqual(parsed.priceFilters[0].value, 100.0)
        XCTAssertTrue(parsed.parsedTerms.contains("Price over 100"))
    }

    func testPriceRange() {
        let parsed = QueryParser.parse("between 30 and 60")
        XCTAssertEqual(parsed.priceFilters.count, 2)
        let types = parsed.priceFilters.map { $0.type }
        XCTAssertTrue(types.contains(.min))
        XCTAssertTrue(types.contains(.max))
        let minFilter = parsed.priceFilters.first { $0.type == .min }
        let maxFilter = parsed.priceFilters.first { $0.type == .max }
        XCTAssertEqual(minFilter?.value, 30.0)
        XCTAssertEqual(maxFilter?.value, 60.0)
    }

    func testCurrencyGBP() {
        let parsed = QueryParser.parse("GBP")
        XCTAssertEqual(parsed.mustClauses.count, 1)
        XCTAssertTrue(parsed.parsedTerms.contains("Currency: \u{00A3}"))
    }

    func testCurrencyDollars() {
        let parsed = QueryParser.parse("dollars")
        XCTAssertEqual(parsed.mustClauses.count, 1)
        XCTAssertTrue(parsed.parsedTerms.contains("Currency: $"))
    }

    func testCurrencyEuros() {
        let parsed = QueryParser.parse("euros")
        XCTAssertEqual(parsed.mustClauses.count, 1)
        XCTAssertTrue(parsed.parsedTerms.contains("Currency: \u{20AC}"))
    }

    func testTextSearch() {
        let parsed = QueryParser.parse("smoky")
        XCTAssertEqual(parsed.shouldClauses.count, 1)
        XCTAssertTrue(parsed.parsedTerms.contains("Text: smoky"))
        XCTAssertEqual(parsed.remainingText, "smoky")
    }

    func testCombinedQuery() {
        let parsed = QueryParser.parse("smoky GBP under 50")
        // Should have: currency must clause, price filter, and text should clause
        XCTAssertFalse(parsed.mustClauses.isEmpty)
        XCTAssertFalse(parsed.shouldClauses.isEmpty)
        XCTAssertFalse(parsed.priceFilters.isEmpty)
        XCTAssertTrue(parsed.hasPriceFilters)
    }

    func testLessThanVariant() {
        let parsed = QueryParser.parse("less than 75")
        XCTAssertEqual(parsed.priceFilters.count, 1)
        XCTAssertEqual(parsed.priceFilters[0].type, .max)
        XCTAssertEqual(parsed.priceFilters[0].value, 75.0)
    }

    func testMoreThanVariant() {
        let parsed = QueryParser.parse("more than 200")
        XCTAssertEqual(parsed.priceFilters.count, 1)
        XCTAssertEqual(parsed.priceFilters[0].type, .min)
        XCTAssertEqual(parsed.priceFilters[0].value, 200.0)
    }

    func testEmptyQuery() {
        let parsed = QueryParser.parse("")
        XCTAssertTrue(parsed.mustClauses.isEmpty)
        XCTAssertTrue(parsed.shouldClauses.isEmpty)
        XCTAssertTrue(parsed.priceFilters.isEmpty)
    }

    // MARK: - Category Tests

    func testCategoryBourbon() {
        let parsed = QueryParser.parse("bourbon")
        XCTAssertEqual(parsed.categoryFilter, .bourbon)
        XCTAssertTrue(parsed.parsedTerms.contains("Category: Bourbon"))
        // Category is applied as a client-side filter, not an ES must clause
        XCTAssertTrue(parsed.mustClauses.isEmpty)
    }

    func testCategoryScotch() {
        let parsed = QueryParser.parse("scotch")
        XCTAssertEqual(parsed.categoryFilter, .scotch)
        XCTAssertTrue(parsed.parsedTerms.contains("Category: Scotch"))
    }

    func testCategoryIrish() {
        let parsed = QueryParser.parse("irish")
        XCTAssertEqual(parsed.categoryFilter, .irish)
        XCTAssertTrue(parsed.parsedTerms.contains("Category: Irish"))
    }

    func testCategoryWithText() {
        let parsed = QueryParser.parse("bourbon smoky")
        XCTAssertEqual(parsed.categoryFilter, .bourbon)
        XCTAssertFalse(parsed.shouldClauses.isEmpty)
        XCTAssertTrue(parsed.parsedTerms.contains("Category: Bourbon"))
    }

    func testCategoryWithPrice() {
        let parsed = QueryParser.parse("japanese under 100")
        XCTAssertEqual(parsed.categoryFilter, .japanese)
        XCTAssertTrue(parsed.hasPriceFilters)
    }

    func testCategoryStrippedFromRemainingText() {
        let parsed = QueryParser.parse("bourbon smoky")
        XCTAssertEqual(parsed.remainingText, "smoky")
    }
}
