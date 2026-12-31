import Foundation

// MARK: - Bartender Models

struct BartenderResponse {
    let message: String
    let suggestions: [WhiskeySuggestion]
}

struct ChatMessage: Identifiable, Equatable {
    let id: UUID
    var text: String
    let isUser: Bool
    let timestamp: Date
    var suggestions: [WhiskeySuggestion]?
    /// How the Bartender found this answer
    var thinking: [ThinkingStep] = []
    var thinkingNote: String?
    var isThinkingFinished = false
    var sources: BartenderSources?
    /// Part of the conversation, unlike the welcome and error messages
    var isConversation = false

    init(id: UUID = UUID(), text: String, isUser: Bool, timestamp: Date = Date(), suggestions: [WhiskeySuggestion]? = nil) {
        self.id = id
        self.text = text
        self.isUser = isUser
        self.timestamp = timestamp
        self.suggestions = suggestions
    }
}

struct WhiskeySuggestion: Identifiable, Equatable {
    let id: String
    let name: String
    let description: String
    let price: String?
    let score: Double?
    let reason: String
    
    static func == (lhs: WhiskeySuggestion, rhs: WhiskeySuggestion) -> Bool {
        lhs.id == rhs.id
    }
}

enum BartenderPrompt: String, CaseIterable {
    case smoothBourbon = "I want a smooth bourbon under $50"
    case peatySingle = "Recommend a peaty single malt"
    case beginnerFriendly = "What's a good whiskey for beginners?"
    case giftIdea = "I need a gift for a whiskey lover"
    case smokyWhiskey = "I love smoky whiskeys"
    case sweetSpicy = "Something sweet and spicy"
    
    var displayText: String {
        switch self {
        case .smoothBourbon: return "Smooth bourbon under $50"
        case .peatySingle: return "Peaty single malt"
        case .beginnerFriendly: return "Good for beginners"
        case .giftIdea: return "Gift idea"
        case .smokyWhiskey: return "Smoky whiskeys"
        case .sweetSpicy: return "Sweet & spicy"
        }
    }
    
    var icon: String {
        switch self {
        case .smoothBourbon: return "dollarsign.circle"
        case .peatySingle: return "smoke"
        case .beginnerFriendly: return "star"
        case .giftIdea: return "gift"
        case .smokyWhiskey: return "flame"
        case .sweetSpicy: return "sparkles"
        }
    }
}

// MARK: - Whiskey API Client

/// All of the app's data comes from whiskeyweds.com, so no database address or key ships in the app.
final class WhiskeyAPIClient: Sendable {
    static let shared = WhiskeyAPIClient()
    static let baseURL = "https://whiskeyweds.com/api/whiskey"

    private let session: URLSession

    init(session: URLSession? = nil) {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 60
        config.timeoutIntervalForResource = 120
        self.session = session ?? URLSession(configuration: config)
    }

    // MARK: - Reviews

    struct SearchResults {
        let reviews: [ScotchReview]
        let total: Int
        let parsedTerms: [String]
    }

    func search(query: String, size: Int = 20, from: Int = 0) async throws -> SearchResults {
        let reply: APIReviewList = try await send("GET", ["search"], query: [
            "q": query, "size": "\(size)", "from_": "\(from)", "mode": "fuzzy"
        ])
        return SearchResults(
            reviews: reply.results.map(\.review),
            total: reply.total ?? reply.results.count,
            parsedTerms: reply.parsedTerms ?? []
        )
    }

    func count() async throws -> Int {
        let reply: APICount = try await send("GET", ["count"])
        return reply.count
    }

    func allNames() async throws -> [(name: String, category: String?)] {
        let reply: APINames = try await send("GET", ["names"])
        return reply.names.map { (name: $0, category: reply.categories?[$0] ?? nil) }
    }

    func details(name: String) async throws -> [ScotchReview] {
        let reply: APIReviewList = try await send("GET", ["details"], query: ["name": name])
        return reply.results.map(\.review)
    }

    // MARK: - Reference Standards

    func fetchStandards() async throws -> [WhiskeyStandard] {
        let reply: APIStandards = try await send("GET", ["standards"])
        return reply.standards
    }

    func fetchStandard(id: String) async throws -> WhiskeyStandard? {
        try await fetchStandards().first { $0.standardId == id }
    }

    func fetchReviewsByStandard(standardId: String, size: Int = 100) async throws -> [ScotchReview] {
        let reply: APIReviewList = try await send("GET", ["reviews", "by-standard"], query: [
            "standard_id": standardId, "size": "\(size)", "sort": "points"
        ])
        return reply.results.map(\.review)
    }

    // MARK: - Account

    /// Finds the account for this username and email, or creates it.
    func signIn(username: String, email: String) async throws -> APIAccount {
        try await send("POST", ["login"], body: ["username": username, "email": email])
    }

    // MARK: - Favorites

    func fetchFavorites(userUUID: String) async throws -> [FavoriteScotch] {
        let reply: APIFavorites = try await send("GET", ["favorites", userUUID])
        return reply.favorites.map { FavoriteScotch($0, userUUID: userUUID) }
    }

    /// Saving a favorite that already exists leaves it, and its tasting notes, unchanged.
    func addFavorite(_ favorite: FavoriteScotch, userUUID: String) async throws {
        var body = [
            "user_uuid": userUUID,
            "scotch_id": favorite.scotchId,
            "name": favorite.name,
            "description": favorite.descriptionText
        ]
        body["price"] = favorite.price
        body["currency"] = favorite.currency
        body["category"] = favorite.category
        let _: APIErrorReply = try await send("POST", ["favorites"], body: body)
    }

    func removeFavorite(userUUID: String, scotchId: String) async throws {
        let _: APIErrorReply = try await send("DELETE", ["favorites", userUUID, scotchId])
    }

    /// Saves the note on a favorite and returns it as stored. Blank clears it.
    func saveNotes(_ notes: String, userUUID: String, scotchId: String) async throws -> String {
        let reply: APISavedNotes = try await send(
            "PUT", ["favorites", userUUID, scotchId, "notes"], body: ["notes": notes]
        )
        return reply.tastingNotes
    }

    /// Copies favorites, with their notes, to another account. The originals stay,
    /// and notes already on the other account are never replaced.
    func copyFavorites(from oldUUID: String, to newUUID: String) async throws {
        let existing = try await fetchFavorites(userUUID: newUUID)
        let saved = Set(existing.map(\.scotchId))
        let withNotes = Set(existing.filter(\.hasNotes).map(\.scotchId))
        // Oldest first, so the newest favorites stay at the top
        for favorite in try await fetchFavorites(userUUID: oldUUID).reversed() {
            if !saved.contains(favorite.scotchId) {
                try await addFavorite(favorite, userUUID: newUUID)
            }
            if favorite.hasNotes, !withNotes.contains(favorite.scotchId), let notes = favorite.tastingNotes {
                _ = try await saveNotes(notes, userUUID: newUUID, scotchId: favorite.scotchId)
            }
        }
    }

    // MARK: - Featured Whiskey

    func fetchCurrentFeatured() async throws -> FeaturedWhiskey? {
        let reply: APICurrentFeatured = try await send("GET", ["featured"])
        return reply.featured?.featured
    }

    // MARK: - Admin (the website checks the passcode)

    func fetchAllUsers() async throws -> [UserInfo] {
        let reply: APIUsers = try await send("GET", ["admin", "users"], admin: true)
        return reply.users.map {
            UserInfo(id: $0.uuid, username: $0.username ?? "", email: $0.email ?? "",
                     createdAt: APIDate.parse($0.createdAt), lastLogin: APIDate.parse($0.lastLogin))
        }
    }

    func fetchFeaturedHistory() async throws -> [FeaturedWhiskey] {
        let reply: APIFeaturedHistory = try await send("GET", ["admin", "featured"], admin: true)
        return reply.history.map(\.featured)
    }

    /// Features a whiskey now, or edits an earlier one when given its ID.
    func saveFeaturedWhiskey(id: String? = nil, name: String, setBy: String, notes: String?) async throws {
        let _: APIErrorReply = try await send(
            id == nil ? "POST" : "PUT",
            ["admin", "featured"] + (id.map { [$0] } ?? []),
            body: ["scotch_name": name, "set_by": setBy, "notes": notes ?? ""],
            admin: true
        )
    }

    // MARK: - Bartender fallback (used only if the streamed answer is empty)
    
    func bartenderChat(userMessage: String, conversationHistory: [ChatMessage] = []) async throws -> BartenderResponse {
        let found = try await search(query: userMessage, size: 5)
        let suggestions = found.reviews.map { review in
            WhiskeySuggestion(
                id: review.id,
                name: review.name,
                description: review.description,
                price: review.price,
                score: review.score,
                reason: generateRecommendationReason(userMessage: userMessage, whiskey: review)
            )
        }

        // Generate AI response text
        let responseText = generateBartenderResponse(userMessage: userMessage, suggestions: suggestions)
        
        return BartenderResponse(message: responseText, suggestions: suggestions)
    }
    
    private func generateRecommendationReason(userMessage: String, whiskey: ScotchReview) -> String {
        let lower = userMessage.lowercased()
        let description = whiskey.description.lowercased()
        
        // Pattern matching for common requests
        if lower.contains("smooth") && description.contains("smooth") {
            return "Known for its smooth, approachable character"
        } else if lower.contains("peaty") || lower.contains("smoky") {
            return "Features distinctive peaty, smoky notes"
        } else if lower.contains("sweet") && description.contains("sweet") {
            return "Offers pleasant sweet flavors"
        } else if lower.contains("spicy") && description.contains("spice") {
            return "Has a nice spicy kick"
        } else if lower.contains("beginner") || lower.contains("new to whiskey") {
            return "Great introduction to quality whiskey"
        } else if lower.contains("gift") {
            return "Makes an impressive gift"
        } else if lower.contains("bourbon") {
            return "Classic bourbon with excellent reviews"
        } else if lower.contains("scotch") {
            return "Fine scotch whisky"
        } else if let price = whiskey.price, lower.contains("under") {
            return "Great value at \(price)"
        } else {
            return "Highly rated and matches your preferences"
        }
    }
    
    private func generateBartenderResponse(userMessage: String, suggestions: [WhiskeySuggestion]) -> String {
        let lower = userMessage.lowercased()
        
        if suggestions.isEmpty {
            return "I couldn't find any whiskeys matching that description. Try being more specific about what you're looking for - flavor profile, price range, or whiskey type."
        }
        
        let count = suggestions.count
        
        // Personalized responses based on query type
        if lower.contains("smooth") {
            return "Here \(count == 1 ? "is a smooth whiskey" : "are \(count) smooth whiskeys") that should fit what you're looking for:"
        } else if lower.contains("peaty") || lower.contains("smoky") {
            return "Perfect! Here \(count == 1 ? "is a peaty whiskey" : "are \(count) peaty whiskeys") with those bold, smoky flavors:"
        } else if lower.contains("beginner") {
            return "Great question! Here \(count == 1 ? "is a beginner-friendly whiskey" : "are \(count) beginner-friendly whiskeys") to start your journey:"
        } else if lower.contains("gift") {
            return "Excellent choice! Here \(count == 1 ? "is a whiskey" : "are \(count) whiskeys") that would make a fantastic gift:"
        } else if lower.contains("bourbon") {
            return "Here \(count == 1 ? "is a bourbon" : "are \(count) bourbons") I'd recommend:"
        } else if lower.contains("scotch") {
            return "Here \(count == 1 ? "is a scotch" : "are \(count) scotches") worth trying:"
        } else if lower.contains("under") {
            return "Here \(count == 1 ? "is a great option" : "are \(count) great options") in your price range:"
        } else {
            return "Based on what you're looking for, here \(count == 1 ? "is my recommendation" : "are my top \(count) recommendations"):"
        }
    }

    // MARK: - Requests

    private static let unreserved = CharacterSet(
        charactersIn: "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~"
    )

    private static func encode(_ text: String) -> String {
        text.addingPercentEncoding(withAllowedCharacters: unreserved) ?? ""
    }

    private func send<Reply: Decodable>(
        _ method: String,
        _ path: [String],
        query: [String: String] = [:],
        body: [String: String]? = nil,
        admin: Bool = false
    ) async throws -> Reply {
        var address = ([Self.baseURL] + path.map(Self.encode)).joined(separator: "/")
        if !query.isEmpty {
            address += "?" + query.map { "\($0.key)=\(Self.encode($0.value))" }.sorted().joined(separator: "&")
        }
        guard let url = URL(string: address) else { throw WhiskeyAPIError.invalidURL }

        var request = URLRequest(url: url)
        request.httpMethod = method
        if let body {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try JSONEncoder().encode(body)
        }
        if admin {
            guard let passcode = AdminPasscode.current else { throw WhiskeyAPIError.wrongPasscode }
            request.setValue(passcode, forHTTPHeaderField: "X-Admin-Key")
        }

        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw WhiskeyAPIError.invalidResponse }
        if http.statusCode == 401 { throw WhiskeyAPIError.wrongPasscode }
        let problem = (try? JSONDecoder().decode(APIErrorReply.self, from: data))?.error
        guard (200...299).contains(http.statusCode), problem == nil else {
            throw WhiskeyAPIError.server(problem ?? "HTTP \(http.statusCode)")
        }
        return try JSONDecoder().decode(Reply.self, from: data)
    }
}

enum WhiskeyAPIError: LocalizedError, Equatable {
    case invalidURL
    case invalidResponse
    case wrongPasscode
    case server(String)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid URL"
        case .invalidResponse: return "Invalid response from server"
        case .wrongPasscode: return "Wrong admin passcode"
        case .server(let message): return "whiskeyweds.com had a problem: \(message)"
        }
    }
}

// MARK: - Bartender ViewModel

@MainActor
final class BartenderViewModel: ObservableObject {
    @Published var messages: [ChatMessage] = []
    @Published var currentInput: String = ""
    @Published var isLoading: Bool = false

    private let client: WhiskeyAPIClient
    private let sseClient: SSEClient
    private var answering: Task<Void, Never>?

    init(client: WhiskeyAPIClient = .shared, sseClient: SSEClient = SSEClient()) {
        self.client = client
        self.sseClient = sseClient
        addWelcomeMessage()
    }

    private func addWelcomeMessage() {
        messages.append(ChatMessage(text: """
        👋 Hi! I'm Rusty, your whiskey bartender.

        I can help you find the perfect whiskey based on:
        - Flavor profile (smoky, sweet, spicy, smooth)
        - Price range
        - Whiskey type (bourbon, scotch, rye, etc.)
        - Experience level
        - Occasion (gift, personal, celebration)

        What are you looking for today?
        """, isUser: false))
    }

    func sendMessage(_ text: String? = nil) {
        let question = (text ?? currentInput).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !isLoading else { return }
        currentInput = ""
        isLoading = true
        answering = Task { await answer(question) }
    }

    func answer(_ question: String) async {
        let history = messages.filter(\.isConversation).suffix(10).map {
            BartenderChatRequest.ChatHistoryItem(role: $0.isUser ? "user" : "assistant", content: $0.text)
        }
        let asked = ChatMessage(text: question, isUser: true)
        let reply = ChatMessage(text: "", isUser: false)
        messages += [asked, reply]
        isLoading = true

        do {
            guard let url = URL(string: "\(WhiskeyAPIClient.baseURL)/bartender/chat") else {
                throw WhiskeyAPIError.invalidURL
            }
            let body = try JSONEncoder().encode(BartenderChatRequest(message: question, history: history))
            var failed = false
            try await sseClient.stream(url: url, body: body) { [weak self] event in
                guard !Task.isCancelled else { return }
                if case .error = event { failed = true }
                self?.update(reply.id) { $0.apply(event) }
            }
            guard !Task.isCancelled else { return }

            if messages.first(where: { $0.id == reply.id })?.text.isEmpty == true {
                // The website had no answer, so suggest whiskeys from a search instead
                let found = try await client.bartenderChat(userMessage: question, conversationHistory: messages)
                guard !Task.isCancelled else { return }
                update(reply.id) {
                    $0.text = found.message
                    $0.suggestions = found.suggestions
                }
            }
            if !failed {
                for id in [asked.id, reply.id] { update(id) { $0.isConversation = true } }
            }
        } catch {
            guard !Task.isCancelled else { return }
            update(reply.id) {
                $0.thinkingNote = "network error"
                let problem = "Sorry, I couldn't finish that: \(error.localizedDescription)"
                $0.text = $0.text.isEmpty ? problem : "\($0.text)\n\n*\(problem)*"
            }
        }
        update(reply.id) { $0.finishThinking() }
        isLoading = false
    }

    private func update(_ id: UUID, _ change: (inout ChatMessage) -> Void) {
        guard let index = messages.lastIndex(where: { $0.id == id }) else { return }
        change(&messages[index])
    }

    func sendQuickPrompt(_ prompt: BartenderPrompt) {
        sendMessage(prompt.rawValue)
    }

    func clearChat() {
        answering?.cancel()
        isLoading = false
        messages.removeAll()
        addWelcomeMessage()
    }
}

extension ChatMessage {
    mutating func apply(_ event: BartenderEvent) {
        switch event {
        case .plan(let steps):
            thinking = steps
        case .step(let step):
            guard let index = thinking.firstIndex(where: { $0.id == step.id }) else { return }
            thinking[index].apply(step)
        case .sources(let found):
            sources = found
        case .delta(let words):
            finishThinking()
            text += words
        case .error(let problem):
            thinkingNote = "error"
            finishThinking()
            let apology = "Sorry, the bartender spilled the drink: \(problem)"
            text = text.isEmpty ? apology : "\(text)\n\n*\(apology)*"
        case .done:
            finishThinking()
        }
    }

    /// Folds up the Thinking panel, with nothing left spinning
    mutating func finishThinking() {
        guard !isThinkingFinished else { return }
        isThinkingFinished = true
        for index in thinking.indices where thinking[index].status == .pending {
            thinking[index].status = .done
        }
    }
}
