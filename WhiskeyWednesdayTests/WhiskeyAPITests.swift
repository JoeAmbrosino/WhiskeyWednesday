import SwiftData
import XCTest
@testable import WhiskeyWednesday

/// Answers the app's requests in place of whiskeyweds.com, so tests never touch real accounts.
final class FakeWebsite: URLProtocol, @unchecked Sendable {
    struct Call {
        let method: String
        let url: String
        let body: [String: String]
    }

    nonisolated(unsafe) static var calls: [Call] = []
    nonisolated(unsafe) static var answer: (Call) -> (Int, String) = { _ in (200, "{}") }

    static func client(_ answer: @escaping (Call) -> (Int, String)) -> WhiskeyAPIClient {
        calls = []
        self.answer = answer
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [FakeWebsite.self]
        return WhiskeyAPIClient(session: URLSession(configuration: config))
    }

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
    override func stopLoading() {}

    override func startLoading() {
        var data = Data()
        if let stream = request.httpBodyStream {
            stream.open()
            var buffer = [UInt8](repeating: 0, count: 4096)
            while case let n = stream.read(&buffer, maxLength: buffer.count), n > 0 {
                data.append(contentsOf: buffer[..<n])
            }
            stream.close()
        }
        let call = Call(method: request.httpMethod ?? "", url: request.url!.absoluteString,
                        body: (try? JSONDecoder().decode([String: String].self, from: data)) ?? [:])
        Self.calls.append(call)
        let (status, text) = Self.answer(call)
        let reply = HTTPURLResponse(url: request.url!, statusCode: status, httpVersion: nil, headerFields: nil)!
        client?.urlProtocol(self, didReceive: reply, cacheStoragePolicy: .notAllowed)
        client?.urlProtocol(self, didLoad: Data(text.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }
}

@MainActor
final class WhiskeyAPITests: XCTestCase {
    private let base = "https://whiskeyweds.com/api/whiskey"
    private var container: ModelContainer?  // users stop working once it is released
    private let websiteID = "1B731351-0000-4000-8000-000000000001"

    func testSearchEncodesTheQueryAndReadsResults() async throws {
        let client = FakeWebsite.client { _ in (200, #"""
        {"results":[{"id":"1","name":"Big Peat","description":"Smoky","price":"$60.0","price_raw":"60.0",
        "currency":"$","category":"bourbon","score":4.2,"name_highlight":"<mark>Big</mark> Peat"}],
        "total":41,"parsed_terms":["Price under 80"]}
        """#) }
        let found = try await client.search(query: "M&S + smoky under $80", size: 20, from: 20)
        let url = FakeWebsite.calls[0].url
        XCTAssertTrue(url.hasPrefix(base + "/search?"))
        XCTAssertTrue(url.contains("q=M%26S%20%2B%20smoky%20under%20%2480"))
        XCTAssertTrue(url.contains("from_=20"))
        XCTAssertEqual(found.total, 41)
        XCTAssertEqual(found.parsedTerms, ["Price under 80"])
        XCTAssertEqual(found.reviews[0].priceDisplay, "$60")
        XCTAssertEqual(found.reviews[0].category, .bourbon)
        XCTAssertEqual(found.reviews[0].nameHighlight, "<mark>Big</mark> Peat")
    }

    func testMissingPriceShowsAsNotAvailable() async throws {
        let client = FakeWebsite.client { _ in
            (200, #"{"results":[{"id":"1","name":"X","price":"N/A","currency":"$"}]}"#)
        }
        let reviews = try await client.details(name: "X")
        XCTAssertEqual(reviews[0].priceDisplay, "N/A")
    }

    func testErrorsAreNotMistakenForEmptyResults() async {
        for reply in [(200, #"{"favorites":[],"error":"HTTP 503"}"#), (502, "bad gateway")] {
            let client = FakeWebsite.client { _ in reply }
            do {
                _ = try await client.fetchFavorites(userUUID: websiteID)
                XCTFail("Expected an error")
            } catch {
                XCTAssertTrue(error is WhiskeyAPIError)
            }
        }
    }

    private func signIn(_ client: WhiskeyAPIClient, savedID: UUID) async throws -> (AuthenticationManager, [User]) {
        let container = try ModelContainer(
            for: User.self, configurations: ModelConfiguration(isStoredInMemoryOnly: true)
        )
        self.container = container
        let context = container.mainContext
        context.insert(User(id: savedID, username: "joe", email: "joe@example.com"))
        try context.save()
        let suite = "WhiskeyAPITests"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        let auth = AuthenticationManager(client: client, defaults: defaults)
        try await auth.signIn(username: "joe", email: "joe@example.com", in: context)
        return (auth, try context.fetch(FetchDescriptor<User>()))
    }

    private var account: String {
        #"{"uuid":"\#(websiteID)","username":"joe","email":"joe@example.com","created_at":"2026-04-01T04:03:06Z"}"#
    }

    func testSignInMovesOldFavoritesAndNotesToTheWebsiteAccount() async throws {
        let oldID = UUID()
        let client = FakeWebsite.client { [account, websiteID] call in
            if call.url.hasSuffix("/login") { return (200, account) }
            if call.method == "GET" && call.url.hasSuffix(oldID.uuidString) {
                return (200, #"""
                {"favorites":[{"scotch_id":"a","name":"A","description":"","price":"60","tasting_notes":"Smoky"},
                {"scotch_id":"b","name":"B","description":"","price":"","tasting_notes":""}]}
                """#)
            }
            if call.method == "GET" && call.url.hasSuffix(websiteID) {
                return (200, #"{"favorites":[{"scotch_id":"b","name":"B","description":""}]}"#)
            }
            return (200, call.method == "PUT" ? #"{"tasting_notes":"Smoky"}"# : #"{"result":"created"}"#)
        }
        let (auth, saved) = try await signIn(client, savedID: oldID)
        XCTAssertEqual(auth.currentUser?.id.uuidString, websiteID)
        XCTAssertEqual(saved.map(\.id.uuidString), [websiteID])
        XCTAssertEqual(auth.pendingMoves, [:])

        let added = FakeWebsite.calls.filter { $0.method == "POST" && $0.url.hasSuffix("/favorites") }
        XCTAssertEqual(added.map { $0.body["scotch_id"] }, ["a"])
        XCTAssertEqual(added.first?.body["user_uuid"], websiteID)
        let notes = FakeWebsite.calls.filter { $0.method == "PUT" }
        XCTAssertEqual(notes.map(\.url), [base + "/favorites/\(websiteID)/a/notes"])
        XCTAssertFalse(FakeWebsite.calls.contains { $0.method == "DELETE" })
    }

    func testCopiedNotesFillGapsButNeverReplaceNotes() async throws {
        let client = FakeWebsite.client { call in
            if call.url.hasSuffix("/OLD") {
                return (200, #"""
                {"favorites":[{"scotch_id":"a","name":"A","description":"","tasting_notes":"Old note"},
                {"scotch_id":"b","name":"B","description":"","tasting_notes":"Old note"}]}
                """#)
            }
            if call.url.hasSuffix("/NEW") {
                return (200, #"""
                {"favorites":[{"scotch_id":"a","name":"A","description":"","tasting_notes":""},
                {"scotch_id":"b","name":"B","description":"","tasting_notes":"New note"}]}
                """#)
            }
            return (200, #"{"tasting_notes":"Old note"}"#)
        }
        try await client.copyFavorites(from: "OLD", to: "NEW")
        let changes = FakeWebsite.calls.filter { $0.method != "GET" }
        XCTAssertEqual(changes.map(\.url), [base + "/favorites/NEW/a/notes"])
        XCTAssertEqual(changes.first?.body, ["notes": "Old note"])
    }

    func testFailedMoveIsKeptForNextTime() async throws {
        let oldID = UUID()
        let client = FakeWebsite.client { [account] call in
            call.url.hasSuffix("/login") ? (200, account) : (502, "{}")
        }
        let (auth, _) = try await signIn(client, savedID: oldID)
        XCTAssertTrue(auth.isAuthenticated)
        XCTAssertEqual(auth.pendingMoves, [oldID.uuidString: websiteID])
    }

    func testMatchingAccountMovesNothing() async throws {
        let client = FakeWebsite.client { [account] _ in (200, account) }
        let (auth, _) = try await signIn(client, savedID: UUID(uuidString: websiteID)!)
        XCTAssertEqual(auth.currentUser?.id.uuidString, websiteID)
        XCTAssertEqual(FakeWebsite.calls.count, 1)
    }

    func testRemovingAFavoriteWithNotesAsksFirst() async throws {
        let client = FakeWebsite.client { call in
            call.method == "GET"
                ? (200, #"{"favorites":[{"scotch_id":"a","name":"A","description":"","tasting_notes":"Smoky"}]}"#)
                : (200, #"{"result":"deleted"}"#)
        }
        let model = FavoritesViewModel(client: client)
        await model.loadFavorites(userUUID: websiteID)
        await model.removeFavorite(at: [0], userUUID: websiteID)
        XCTAssertEqual(model.count, 1)
        XCTAssertEqual(FakeWebsite.calls.count, 1)

        let waiting = try XCTUnwrap(model.pendingRemoval)
        await model.remove(waiting, confirmed: true)
        XCTAssertEqual(model.count, 0)
        XCTAssertEqual(FakeWebsite.calls.last?.method, "DELETE")
    }

    func testAdminRequestsNeedAPasscode() async {
        let client = FakeWebsite.client { _ in (200, #"{"users":[]}"#) }
        AdminPasscode.save(nil)
        do {
            _ = try await client.fetchAllUsers()
            XCTFail("Expected an error")
        } catch {
            XCTAssertEqual(error as? WhiskeyAPIError, .wrongPasscode)
        }
        XCTAssertTrue(FakeWebsite.calls.isEmpty)
    }

    func testSavingNotesUpdatesTheFavorite() async throws {
        var fails = false
        let client = FakeWebsite.client { call in
            if call.method == "GET" {
                return (200, #"{"favorites":[{"scotch_id":"a","name":"A","description":"","tasting_notes":""}]}"#)
            }
            return fails ? (502, #"{"error":"no"}"#) : (200, #"{"tasting_notes":"Smoky","notes_updated_at":"x"}"#)
        }
        let model = FavoritesViewModel(client: client)
        await model.loadFavorites(userUUID: websiteID)
        try await model.saveNotes(" Smoky \n", for: model.favorites[0])
        XCTAssertEqual(model.favorite(for: "a")?.tastingNotes, "Smoky")
        XCTAssertEqual(FakeWebsite.calls.last?.url, base + "/favorites/\(websiteID)/a/notes")

        fails = true
        do {
            try await model.saveNotes("Lost?", for: model.favorites[0])
            XCTFail("Expected an error")
        } catch {}
        XCTAssertEqual(model.favorite(for: "a")?.tastingNotes, "Smoky")
    }

    func testBartenderMarkdownMatchesTheWebsite() {
        let text = """
        ## My pick
        **Ardbeg 10** is smoky
        and bright.

        - **Laphroaig:** bold
        1. First
        > Slainte
        ---
        """
        XCTAssertEqual(BartenderMarkdown.blocks(text), [
            .heading(2, "My pick"), .paragraph("**Ardbeg 10** is smoky\nand bright."),
            .item(marker: "•", text: "**Laphroaig:** bold"), .item(marker: "1.", text: "First"),
            .quote("Slainte"), .rule
        ])
        let line = BartenderMarkdown.inline("**Try [REVIEW: A_b* 1990]** [site](https://x.com) under $50 `neat`")
        XCTAssertEqual(String(line.characters), "Try \u{00A0}REVIEW: A_b* 1990\u{00A0} site under $50 neat")
        XCTAssertFalse(line.runs.contains { $0.link != nil })
        XCTAssertTrue(line.runs.contains { $0.backgroundColor != nil })
    }

    private func bartender(_ events: String) -> BartenderViewModel {
        _ = FakeWebsite.client { _ in (200, events) }
        let config = URLSessionConfiguration.ephemeral
        config.protocolClasses = [FakeWebsite.self]
        return BartenderViewModel(sseClient: SSEClient(session: URLSession(configuration: config)))
    }

    func testBartenderKeepsThinkingAndSourcesWithTheAnswer() async {
        let model = bartender(#"""
        event: plan
        data: {"steps":[{"id":"reviews","label":"Searching scotch reviews"},{"id":"context","label":"Context"},{"id":"generating","label":"Asking Rusty (Claude)"}]}

        event: step
        data: {"id":"reviews","status":"done","count":4,"preview":[{"name":"Ardbeg","meta":"$100"}],"elapsed_ms":135}

        event: step
        data: {"id":"context","status":"done","count":18,"chars":9411,"elapsed_ms":154}

        event: sources
        data: {"distilleries":[{"name":"Ardbeg","founded":1815.0}],"reviews":[{"name":"Ardbeg 10","price":"60.50","review_point":90.0}]}

        event: delta
        data: {"text":"Try **Ard"}

        event: delta
        data: {"text":"beg**\u2014smoky"}

        event: step
        data: {"id":"generating","status":"done","elapsed_ms":7010}

        event: done
        data: {}

        """#)
        await model.answer("peaty?")
        let reply = model.messages.last!
        XCTAssertEqual(reply.text, "Try **Ardbeg**—smoky")
        XCTAssertEqual(reply.thinking.map(\.summary), ["4 matches · 0.14s", "18 hits · 9.4k chars · 0.15s", "7.01s"])
        XCTAssertEqual(reply.thinking.map(\.matches).reduce(0, +), 4)
        XCTAssertTrue(reply.thinking.allSatisfy { $0.status == .done })
        XCTAssertEqual(reply.sources?.count, 2)
        XCTAssertEqual(reply.sources?.distilleries?[0].founded?.displayText, "1815")
        XCTAssertEqual(reply.sources?.reviews?[0].price?.displayText, "60.50")
        XCTAssertEqual(reply.sources?.reviews?[0].reviewPoint?.displayText, "90")
        XCTAssertTrue(reply.isThinkingFinished)
        XCTAssertFalse(model.isLoading)
        XCTAssertEqual(model.messages.map(\.isConversation), [false, true, true])
    }

    func testBartenderShowsErrors() async {
        let model = bartender("event: error\ndata: {\"error\":\"Rusty can't answer right now\"}\n\nevent: done\ndata: {}\n\n")
        await model.answer("hi")
        XCTAssertEqual(model.messages.last?.text, "Sorry, the bartender spilled the drink: Rusty can't answer right now")
        XCTAssertEqual(model.messages.map(\.isConversation), [false, false, false])
    }
}
