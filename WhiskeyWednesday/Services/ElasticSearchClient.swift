import Foundation

// MARK: - Bartender Models

struct BartenderResponse {
    let message: String
    let suggestions: [WhiskeySuggestion]
}

struct ChatMessage: Identifiable, Equatable {
    let id: UUID
    let text: String
    let isUser: Bool
    let timestamp: Date
    let suggestions: [WhiskeySuggestion]?
    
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

final class ElasticSearchClient: Sendable {
    static let shared = ElasticSearchClient()

    private let baseURL = "https://whiskey.es.us-east-2.aws.elastic-cloud.com"
    private let apiKey = "T3ZUa2Nwc0J1ejF5dkcxZGxxY0g6alpmYW9fSEFURVdhRHBmZkZ4SHZGdw=="
    private let index = "scotch_review"
    private let favoritesIndex = "whiskey_favorites"
    private let featuredIndex = "whiskey_featured"
    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 60
        config.timeoutIntervalForResource = 120
        self.session = URLSession(configuration: config)
    }

    private var authHeaders: [String: String] {
        [
            "Authorization": "ApiKey \(apiKey)",
            "Content-Type": "application/json"
        ]
    }

    // MARK: - Search

    func search(query: String, size: Int = 20, from: Int = 0, mode: String = "semantic") async throws -> ESSearchResponse {
        let parsed = QueryParser.parse(query)
        let esQuery = QueryBuilder.build(from: parsed)
        let body = QueryBuilder.buildRequestBody(
            query: esQuery,
            size: size,
            from: from,
            hasPriceFilters: parsed.hasPriceFilters
        )

        print("🔍 Search request for: \(query)")
        let startTime = Date()
        let data = try await post(path: "/\(index)/_search", body: body)
        let elapsed = Date().timeIntervalSince(startTime)
        print("✅ Search completed in \(String(format: "%.2f", elapsed))s")

        do {
            let searchResponse = try JSONDecoder().decode(ESSearchResponse.self, from: data)
            print("📊 Found \(searchResponse.hits.total.value) results")
            return searchResponse
        } catch {
            print("❌ Decoding error: \(error)")
            throw error
        }
    }

    // MARK: - Count

    func count() async throws -> Int {
        let data = try await get(path: "/\(index)/_count")
        let response = try JSONDecoder().decode(ESCountResponse.self, from: data)
        return response.count
    }

    // MARK: - All Names

    func allNames() async throws -> [(name: String, category: String?)] {
        let body: [String: Any] = [
            "size": 10000,
            "_source": ["name", "category"],
            "query": ["exists": ["field": "name"]]
        ]
        let data = try await post(path: "/\(index)/_search", body: body)
        let response = try JSONDecoder().decode(ESSearchResponse.self, from: data)
        var nameMap: [String: String?] = [:]
        for hit in response.hits.hits {
            if let name = hit._source.name, nameMap[name] == nil {
                nameMap[name] = hit._source.category
            }
        }
        return nameMap.map { (name: $0.key, category: $0.value) }.sorted { $0.name < $1.name }
    }

    // MARK: - Details by Name

    func details(name: String) async throws -> ESSearchResponse {
        let body: [String: Any] = [
            "size": 100,
            "_source": ["name", "description", "price", "currency", "category"],
            "query": ["match_phrase": ["name": name]]
        ]
        let data = try await post(path: "/\(index)/_search", body: body)
        return try JSONDecoder().decode(ESSearchResponse.self, from: data)
    }

    // MARK: - User Login/Registration

    @discardableResult
    func indexUser(id: UUID, username: String, email: String, createdAt: Date) async throws -> Data {
        let formatter = ISO8601DateFormatter()
        let body: [String: Any] = [
            "uuid": id.uuidString,
            "username": username,
            "email": email,
            "created_at": formatter.string(from: createdAt),
            "last_login": formatter.string(from: Date())
        ]
        return try await put(path: "/whiskey_users/_doc/\(id.uuidString)", body: body)
    }

    func fetchAllUsers() async throws -> [UserInfo] {
        let body: [String: Any] = [
            "size": 100,
            "sort": [["last_login": ["order": "desc"]]]
        ]
        let data = try await post(path: "/whiskey_users/_search", body: body)
        let response = try iso8601Decoder.decode(ESUserResponse.self, from: data)
        return response.hits.hits.map { hit in
            let src = hit._source
            return UserInfo(
                id: src.uuid,
                username: src.username,
                email: src.email,
                createdAt: src.createdAt,
                lastLogin: src.lastLogin
            )
        }
    }

    // MARK: - Favorites

    @discardableResult
    func addFavorite(userUUID: String, review: ScotchReview) async throws -> Data {
        let docID = "\(userUUID)_\(review.id)"
        var body: [String: Any] = [
            "user_uuid": userUUID,
            "scotch_id": review.id,
            "name": review.name,
            "description": review.description,
            "date_added": ISO8601DateFormatter().string(from: Date())
        ]
        if let price = review.price { body["price"] = price }
        if let currency = review.currency { body["currency"] = currency }
        if let category = review.category { body["category"] = category.rawValue }
        return try await put(path: "/\(favoritesIndex)/_doc/\(docID)", body: body)
    }

    @discardableResult
    func removeFavorite(userUUID: String, scotchId: String) async throws -> Data {
        let docID = "\(userUUID)_\(scotchId)"
        return try await delete(path: "/\(favoritesIndex)/_doc/\(docID)")
    }

    func fetchFavorites(userUUID: String) async throws -> [FavoriteScotch] {
        let body: [String: Any] = [
            "size": 10000,
            "query": ["term": ["user_uuid.keyword": userUUID]],
            "sort": [["date_added": ["order": "desc"]]]
        ]
        let data = try await post(path: "/\(favoritesIndex)/_search", body: body)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let response = try decoder.decode(ESFavoritesResponse.self, from: data)
        return response.hits.hits.map { $0._source }
    }

    // MARK: - Reference Standards

    func fetchStandards() async throws -> [WhiskeyStandard] {
        let body: [String: Any] = [
            "size": 100,
            "query": ["match_all": [:]],
            "sort": [
                ["source": ["order": "asc"]],
                ["category_name.keyword": ["order": "asc"]]
            ]
        ]
        let data = try await post(path: "/whiskey_reference_standards/_search", body: body)
        let response = try JSONDecoder().decode(ESStandardsResponse.self, from: data)
        return response.hits.hits.map { $0._source }
    }

    // MARK: - Single Standard Lookup

    func fetchStandard(id: String) async throws -> WhiskeyStandard? {
        let data = try await get(path: "/whiskey_reference_standards/_doc/\(id)")
        let response = try JSONDecoder().decode(ESStandardGetResponse.self, from: data)
        return response._source
    }

    // MARK: - Reviews by Standard

    func fetchReviewsByStandard(standardId: String, size: Int = 100) async throws -> [ScotchReview] {
        let body: [String: Any] = [
            "size": size,
            "query": ["term": ["standard_id.keyword": standardId]],
            "sort": [["review_point": ["order": "desc"]]]
        ]
        let data = try await post(path: "/\(index)/_search", body: body)
        let searchResponse = try JSONDecoder().decode(ESSearchResponse.self, from: data)
        return searchResponse.hits.hits.compactMap { hit in
            guard let name = hit._source.name else { return nil }
            let src = hit._source
            let priceRaw = src.price?.stringValue ?? src.Price?.stringValue
            let category = src.category.flatMap { WhiskeyCategory(rawValue: $0) }
                ?? WhiskeyCategory.classify(name: name, description: src.description ?? "")
            return ScotchReview(
                id: hit._id,
                name: name,
                description: src.description ?? "",
                price: priceRaw,
                currency: src.currency,
                score: src.reviewPoint.map { Double($0) },
                category: category,
                standardId: src.standardId
            )
        }
    }

    // MARK: - Featured Whiskey

    private var iso8601Decoder: JSONDecoder {
        let d = JSONDecoder()
        d.dateDecodingStrategy = .iso8601
        return d
    }

    func fetchCurrentFeatured() async throws -> FeaturedWhiskey? {
        let body: [String: Any] = [
            "size": 1,
            "query": ["match_all": [:]],
            "sort": [["featured_date": ["order": "desc"]]]
        ]
        let data = try await post(path: "/\(featuredIndex)/_search", body: body)
        let response = try iso8601Decoder.decode(ESFeaturedResponse.self, from: data)
        guard let hit = response.hits.hits.first else { return nil }
        let src = hit._source
        return FeaturedWhiskey(id: hit._id, scotchName: src.scotchName,
                               featuredDate: src.featuredDate, setBy: src.setBy, notes: src.notes)
    }

    func fetchFeaturedHistory() async throws -> [FeaturedWhiskey] {
        let body: [String: Any] = [
            "size": 50,
            "query": ["match_all": [:]],
            "sort": [["featured_date": ["order": "desc"]]]
        ]
        let data = try await post(path: "/\(featuredIndex)/_search", body: body)
        let response = try iso8601Decoder.decode(ESFeaturedResponse.self, from: data)
        return response.hits.hits.map { hit in
            let src = hit._source
            return FeaturedWhiskey(id: hit._id, scotchName: src.scotchName,
                                   featuredDate: src.featuredDate, setBy: src.setBy, notes: src.notes)
        }
    }

    @discardableResult
    func setFeaturedWhiskey(name: String, setBy: String, notes: String?) async throws -> Data {
        var body: [String: Any] = [
            "scotch_name": name,
            "featured_date": ISO8601DateFormatter().string(from: Date()),
            "set_by": setBy
        ]
        if let notes, !notes.isEmpty { body["notes"] = notes }
        return try await post(path: "/\(featuredIndex)/_doc", body: body)
    }

    @discardableResult
    func updateFeaturedWhiskey(id: String, name: String, setBy: String, notes: String?, featuredDate: Date) async throws -> Data {
        var body: [String: Any] = [
            "scotch_name": name,
            "featured_date": ISO8601DateFormatter().string(from: featuredDate),
            "set_by": setBy
        ]
        if let notes, !notes.isEmpty { body["notes"] = notes }
        return try await put(path: "/\(featuredIndex)/_doc/\(id)", body: body)
    }

    // MARK: - Bartender AI (Will be replaced with SSE streaming in Phase 2)
    
    func bartenderChat(userMessage: String, conversationHistory: [ChatMessage] = []) async throws -> BartenderResponse {
        // TEMPORARY: Using search API until SSE streaming is implemented
        let searchResults = try await search(query: userMessage, size: 5, mode: "semantic")
        
        // Convert to whiskey suggestions
        let suggestions = searchResults.hits.hits.compactMap { hit -> WhiskeySuggestion? in
            guard let name = hit._source.name else { return nil }
            let src = hit._source
            let priceRaw = src.price?.stringValue ?? src.Price?.stringValue
            
            // Generate a reason based on the query
            let reason = generateRecommendationReason(userMessage: userMessage, whiskey: src)
            
            return WhiskeySuggestion(
                id: hit._id,
                name: name,
                description: src.description ?? "",
                price: priceRaw,
                score: src.reviewPoint.map { Double($0) },
                reason: reason
            )
        }
        
        // Generate AI response text
        let responseText = generateBartenderResponse(userMessage: userMessage, suggestions: suggestions)
        
        return BartenderResponse(message: responseText, suggestions: suggestions)
    }
    
    private func generateRecommendationReason(userMessage: String, whiskey: ESSearchResponse.ESSource) -> String {
        let lower = userMessage.lowercased()
        let description = whiskey.description?.lowercased() ?? ""
        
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
        } else if let price = whiskey.price?.stringValue, lower.contains("under") {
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

    // MARK: - Private HTTP Methods

    private func get(path: String) async throws -> Data {
        guard let url = URL(string: baseURL + path) else {
            throw ESError.invalidURL
        }
        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        for (key, value) in authHeaders {
            request.setValue(value, forHTTPHeaderField: key)
        }
        let (data, response) = try await session.data(for: request)
        try validateResponse(response)
        return data
    }

    private func post(path: String, body: [String: Any]) async throws -> Data {
        guard let url = URL(string: baseURL + path) else {
            throw ESError.invalidURL
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        for (key, value) in authHeaders {
            request.setValue(value, forHTTPHeaderField: key)
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await session.data(for: request)
        try validateResponse(response)
        return data
    }

    private func put(path: String, body: [String: Any]) async throws -> Data {
        guard let url = URL(string: baseURL + path) else {
            throw ESError.invalidURL
        }
        var request = URLRequest(url: url)
        request.httpMethod = "PUT"
        for (key, value) in authHeaders {
            request.setValue(value, forHTTPHeaderField: key)
        }
        request.httpBody = try JSONSerialization.data(withJSONObject: body)
        let (data, response) = try await session.data(for: request)
        try validateResponse(response)
        return data
    }

    private func delete(path: String) async throws -> Data {
        guard let url = URL(string: baseURL + path) else {
            throw ESError.invalidURL
        }
        var request = URLRequest(url: url)
        request.httpMethod = "DELETE"
        for (key, value) in authHeaders {
            request.setValue(value, forHTTPHeaderField: key)
        }
        let (data, response) = try await session.data(for: request)
        try validateResponse(response)
        return data
    }

    private func validateResponse(_ response: URLResponse) throws {
        guard let httpResponse = response as? HTTPURLResponse else {
            throw ESError.invalidResponse
        }
        guard (200...299).contains(httpResponse.statusCode) else {
            throw ESError.httpError(statusCode: httpResponse.statusCode)
        }
    }
}

enum ESError: LocalizedError {
    case invalidURL
    case invalidResponse
    case httpError(statusCode: Int)

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid URL"
        case .invalidResponse: return "Invalid response from server"
        case .httpError(let code): return "HTTP error \(code)"
        }
    }
}
// MARK: - Bartender ViewModel

@MainActor
final class BartenderViewModel: ObservableObject {
    @Published var messages: [ChatMessage] = []
    @Published var currentInput: String = ""
    @Published var isLoading: Bool = false
    @Published var isStreaming: Bool = false
    @Published var errorMessage: String?
    
    // SSE streaming state
    @Published var currentThinkingSteps: [StepEvent] = []
    @Published var currentSources: [Citation] = []
    @Published var streamingText: String = ""
    @Published var showThinkingPanel: Bool = false
    @Published var thinkingPanelExpanded: Bool = true
    @Published var sourcesPanelExpanded: Bool = false
    @Published var currentPlan: String = ""
    @Published var contextSummary: String = ""
    
    private let client = ElasticSearchClient.shared
    private let sseClient = SSEClient()
    
    init() {
        addWelcomeMessage()
    }
    
    private func addWelcomeMessage() {
        let welcomeText = """
        👋 Hi! I'm Rusty, your whiskey bartender.
        
        I can help you find the perfect whiskey based on:
        • Flavor profile (smoky, sweet, spicy, smooth)
        • Price range
        • Whiskey type (bourbon, scotch, rye, etc.)
        • Experience level
        • Occasion (gift, personal, celebration)
        
        What are you looking for today?
        """
        
        let welcome = ChatMessage(
            text: welcomeText,
            isUser: false,
            suggestions: nil
        )
        messages.append(welcome)
    }
    
    func sendMessage(_ text: String? = nil) {
        print("🚀 SENDMESSAGE CALLED - NEW CODE IS RUNNING!")
        let messageText = text ?? currentInput.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !messageText.isEmpty else { return }
        
        let userMessage = ChatMessage(
            text: messageText,
            isUser: true
        )
        messages.append(userMessage)
        
        currentInput = ""
        
        Task {
            await streamBartenderResponse(for: messageText)
        }
    }
    
    private func streamBartenderResponse(for userMessage: String) async {
        isLoading = true
        isStreaming = true
        errorMessage = nil
        
        // Reset streaming state
        currentThinkingSteps = []
        currentSources = []
        streamingText = ""
        showThinkingPanel = false
        thinkingPanelExpanded = true
        sourcesPanelExpanded = false
        currentPlan = ""
        contextSummary = ""
        
        do {
            // Build request body
            let history = messages.suffix(10).compactMap { msg -> BartenderChatRequest.ChatHistoryItem? in
                BartenderChatRequest.ChatHistoryItem(
                    role: msg.isUser ? "user" : "assistant",
                    content: msg.text
                )
            }
            
            let requestBody = BartenderChatRequest(message: userMessage, history: Array(history))
            let jsonData = try JSONEncoder().encode(requestBody)
            
            guard let url = URL(string: "https://whiskeyweds.com/api/whiskey/bartender/chat") else {
                throw ESError.invalidURL
            }
            
            print("🔵 Connecting to bartender SSE at \(url.absoluteString)")
            
            // Connect to SSE stream
            try await sseClient.connect(url: url, method: "POST", body: jsonData) { [weak self] event in
                Task { @MainActor in
                    print("📥 Received SSE event: \(event)")
                    self?.handleSSEEvent(event)
                }
            }
            
            print("✅ SSE stream completed. Final text length: \(streamingText.count)")
            
            // Stream completed - add final message (only if we got content)
            if !streamingText.isEmpty {
                let finalMessage = ChatMessage(
                    text: streamingText,
                    isUser: false,
                    suggestions: nil
                )
                messages.append(finalMessage)
            } else {
                print("⚠️ No streaming text received from SSE")
                // Fallback to old chat method if SSE didn't work
                let response = try await client.bartenderChat(
                    userMessage: userMessage,
                    conversationHistory: messages
                )
                
                let aiMessage = ChatMessage(
                    text: response.message,
                    isUser: false,
                    suggestions: response.suggestions
                )
                messages.append(aiMessage)
            }
            
        } catch {
            print("❌ SSE Error: \(error)")
            errorMessage = "Sorry, I couldn't process that. Please try again."
            
            let errorMsg = ChatMessage(
                text: "Sorry, I encountered an error: \(error.localizedDescription)",
                isUser: false
            )
            messages.append(errorMsg)
        }
        
        isLoading = false
        isStreaming = false
    }
    
    private func handleSSEEvent(_ event: BartenderSSEEvent) {
        print("🎯 handleSSEEvent called with: \(event)")
        
        switch event {
        case .plan(let content):
            print("📋 PLAN event: \(content)")
            currentPlan = content
            showThinkingPanel = true
            print("   showThinkingPanel = \(showThinkingPanel)")
            // Initialize placeholder steps
            currentThinkingSteps = [
                StepEvent(number: 1, title: "Cocktails", count: nil, elapsedMs: nil, preview: nil),
                StepEvent(number: 2, title: "Distilleries", count: nil, elapsedMs: nil, preview: nil),
                StepEvent(number: 3, title: "Trivia", count: nil, elapsedMs: nil, preview: nil),
                StepEvent(number: 4, title: "Reviews", count: nil, elapsedMs: nil, preview: nil),
                StepEvent(number: 5, title: "Context", count: nil, elapsedMs: nil, preview: nil),
                StepEvent(number: 6, title: "Generating", count: nil, elapsedMs: nil, preview: nil)
            ]
            print("   Created \(currentThinkingSteps.count) placeholder steps")
            
        case .step(let stepEvent):
            print("📍 STEP event: #\(stepEvent.number) - \(stepEvent.title) - complete: \(stepEvent.isComplete)")
            // Update the corresponding step
            if let index = currentThinkingSteps.firstIndex(where: { $0.number == stepEvent.number }) {
                currentThinkingSteps[index] = stepEvent
                print("   Updated step at index \(index)")
            } else {
                print("   ⚠️ Could not find step with number \(stepEvent.number)")
            }
            
        case .context(let contextEvent):
            print("📝 CONTEXT event: \(contextEvent.summary)")
            contextSummary = contextEvent.summary
            
        case .sources(let sourcesEvent):
            print("📚 SOURCES event: \(sourcesEvent.citations.count) citations")
            currentSources = sourcesEvent.citations
            
        case .generating:
            print("⚡ GENERATING event - collapsing thinking panel")
            // Auto-collapse thinking panel when generation starts
            thinkingPanelExpanded = false
            
        case .delta(let text):
            print("💬 DELTA event: \(text.prefix(20))...")
            streamingText += text
            
        case .done:
            print("✅ DONE event")
            // Stream complete
            break
        }
        
        print("   Current state: isStreaming=\(isStreaming), showThinkingPanel=\(showThinkingPanel), steps=\(currentThinkingSteps.count), text=\(streamingText.count) chars")
    }
    
    func sendQuickPrompt(_ prompt: BartenderPrompt) {
        sendMessage(prompt.rawValue)
    }
    
    func clearChat() {
        messages.removeAll()
        addWelcomeMessage()
        currentThinkingSteps = []
        currentSources = []
        streamingText = ""
        showThinkingPanel = false
    }
    
    func toggleThinkingPanel() {
        thinkingPanelExpanded.toggle()
    }
    
    func toggleSourcesPanel() {
        sourcesPanelExpanded.toggle()
    }
}

