import XCTest
@testable import WhiskeyWednesday

final class QueryBuilderTests: XCTestCase {

    func testEmptyQueryProducesMatchAll() {
        let parsed = ParsedQuery()
        let query = QueryBuilder.build(from: parsed)
        XCTAssertNotNil(query["match_all"])
    }

    func testMustOnlyQuery() {
        var parsed = ParsedQuery()
        parsed.mustClauses = [["match_phrase": ["name": "Highland Park"]]]
        let query = QueryBuilder.build(from: parsed)
        let boolQuery = query["bool"] as? [String: Any]
        XCTAssertNotNil(boolQuery)
        XCTAssertNotNil(boolQuery?["must"])
        XCTAssertNil(boolQuery?["should"])
    }

    func testShouldOnlyQuery() {
        var parsed = ParsedQuery()
        parsed.shouldClauses = [["multi_match": ["query": "smoky"]]]
        let query = QueryBuilder.build(from: parsed)
        let boolQuery = query["bool"] as? [String: Any]
        XCTAssertNotNil(boolQuery)
        XCTAssertNotNil(boolQuery?["should"])
        XCTAssertEqual(boolQuery?["minimum_should_match"] as? Int, 1)
    }

    func testCombinedQueryMinimumShouldMatch() {
        var parsed = ParsedQuery()
        parsed.mustClauses = [["match": ["currency": "£"]]]
        parsed.shouldClauses = [["multi_match": ["query": "smoky"]]]
        let query = QueryBuilder.build(from: parsed)
        let boolQuery = query["bool"] as? [String: Any]
        XCTAssertNotNil(boolQuery?["must"])
        XCTAssertNotNil(boolQuery?["should"])
        XCTAssertEqual(boolQuery?["minimum_should_match"] as? Int, 0)
    }

    func testRequestBodyWithPriceFilters() {
        let query: [String: Any] = ["match_all": [String: String]()]
        let body = QueryBuilder.buildRequestBody(
            query: query, size: 20, from: 0, hasPriceFilters: true
        )
        // With price filters, should fetch larger set from offset 0
        XCTAssertEqual(body["from"] as? Int, 0)
        let fetchSize = body["size"] as? Int ?? 0
        XCTAssertGreaterThan(fetchSize, 20)
    }

    func testRequestBodyWithoutPriceFilters() {
        let query: [String: Any] = ["match_all": [String: String]()]
        let body = QueryBuilder.buildRequestBody(
            query: query, size: 20, from: 40, hasPriceFilters: false
        )
        XCTAssertEqual(body["size"] as? Int, 20)
        XCTAssertEqual(body["from"] as? Int, 40)
    }

    func testCategoryTermQuery() {
        var parsed = ParsedQuery()
        parsed.categoryFilter = .bourbon
        parsed.mustClauses = [["term": ["category": "bourbon"]]]
        let query = QueryBuilder.build(from: parsed)
        let boolQuery = query["bool"] as? [String: Any]
        XCTAssertNotNil(boolQuery)
        let must = boolQuery?["must"] as? [[String: Any]]
        XCTAssertNotNil(must)
        XCTAssertEqual(must?.count, 1)
        let termClause = must?.first?["term"] as? [String: String]
        XCTAssertEqual(termClause?["category"], "bourbon")
    }
}
