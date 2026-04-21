import Foundation

// MARK: - Bartender Response (from Elasticsearch)

struct BartenderResponse {
    let message: String
    let suggestions: [WhiskeySuggestion]
}

// MARK: - Chat Message Model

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

// MARK: - Whiskey Suggestion Model

struct WhiskeySuggestion: Identifiable, Equatable {
    let id: String
    let name: String
    let description: String
    let price: String?
    let score: Double?
    let reason: String // Why this was recommended
    
    static func == (lhs: WhiskeySuggestion, rhs: WhiskeySuggestion) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - Quick Prompt Templates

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
