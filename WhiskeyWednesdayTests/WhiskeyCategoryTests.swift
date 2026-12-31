import XCTest
@testable import WhiskeyWednesday

final class WhiskeyCategoryTests: XCTestCase {

    func testClassifyBourbon() {
        XCTAssertEqual(WhiskeyCategory.classify(name: "Maker's Mark"), .bourbon)
        XCTAssertEqual(WhiskeyCategory.classify(name: "Wild Turkey 101"), .bourbon)
        XCTAssertEqual(WhiskeyCategory.classify(name: "Buffalo Trace"), .bourbon)
        XCTAssertEqual(WhiskeyCategory.classify(name: "Some Bourbon Whiskey"), .bourbon)
    }

    func testClassifyScotch() {
        XCTAssertEqual(WhiskeyCategory.classify(name: "Highland Park 12"), .scotch)
        XCTAssertEqual(WhiskeyCategory.classify(name: "Laphroaig", description: "Islay single malt"), .scotch)
        XCTAssertEqual(WhiskeyCategory.classify(name: "Glenfiddich", description: "Speyside single malt"), .scotch)
    }

    func testClassifyIrish() {
        XCTAssertEqual(WhiskeyCategory.classify(name: "Jameson"), .irish)
        XCTAssertEqual(WhiskeyCategory.classify(name: "Bushmills"), .irish)
        XCTAssertEqual(WhiskeyCategory.classify(name: "Redbreast 12"), .irish)
        XCTAssertEqual(WhiskeyCategory.classify(name: "Tullamore Dew"), .irish)
    }

    func testClassifyJapanese() {
        XCTAssertEqual(WhiskeyCategory.classify(name: "Yamazaki 12"), .japanese)
        XCTAssertEqual(WhiskeyCategory.classify(name: "Hibiki Harmony"), .japanese)
        XCTAssertEqual(WhiskeyCategory.classify(name: "Nikka Coffey Grain"), .japanese)
    }

    func testClassifyTennessee() {
        XCTAssertEqual(WhiskeyCategory.classify(name: "Jack Daniel's Old No. 7"), .tennessee)
        XCTAssertEqual(WhiskeyCategory.classify(name: "George Dickel"), .tennessee)
        XCTAssertEqual(WhiskeyCategory.classify(name: "Tennessee Whiskey"), .tennessee)
    }

    func testClassifyRye() {
        XCTAssertEqual(WhiskeyCategory.classify(name: "Sazerac Rye"), .rye)
        XCTAssertEqual(WhiskeyCategory.classify(name: "Rittenhouse Rye"), .rye)
        XCTAssertEqual(WhiskeyCategory.classify(name: "Straight Rye Whiskey"), .rye)
    }

    func testClassifyCanadian() {
        XCTAssertEqual(WhiskeyCategory.classify(name: "Crown Royal"), .canadian)
        XCTAssertEqual(WhiskeyCategory.classify(name: "Canadian Club"), .canadian)
    }

    func testTennesseeBeforeBourbon() {
        // Jack Daniel's should be Tennessee, not bourbon
        let result = WhiskeyCategory.classify(name: "Jack Daniel's Single Barrel", description: "Tennessee bourbon")
        XCTAssertEqual(result, .tennessee)
    }

    func testUnknownDefaultsToOther() {
        XCTAssertEqual(WhiskeyCategory.classify(name: "Mystery Whisky"), .other)
    }

    func testAllCasesHaveDisplayName() {
        for category in WhiskeyCategory.allCases {
            XCTAssertFalse(category.displayName.isEmpty)
        }
    }

    func testAllCasesHaveIcon() {
        for category in WhiskeyCategory.allCases {
            XCTAssertFalse(category.icon.isEmpty)
        }
    }

    func testCodableRoundTrip() throws {
        for category in WhiskeyCategory.allCases {
            let data = try JSONEncoder().encode(category)
            let decoded = try JSONDecoder().decode(WhiskeyCategory.self, from: data)
            XCTAssertEqual(category, decoded)
        }
    }

    func testReadsTheWebsitesCategories() {
        XCTAssertEqual(WhiskeyCategory(label: "Single Malt Scotch"), .scotch)
        XCTAssertEqual(WhiskeyCategory(label: "Blended Malt Scotch Whisky"), .scotch)
        XCTAssertEqual(WhiskeyCategory(label: "Single Grain Whisky"), .scotch)
        XCTAssertEqual(WhiskeyCategory(label: "bourbon"), .bourbon)
        XCTAssertNil(WhiskeyCategory(label: "something new"))
    }
}
