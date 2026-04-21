import Foundation

// MARK: - SSE Event Models

/// Represents a Server-Sent Event from the bartender chat endpoint
enum BartenderSSEEvent: Codable {
    case plan(String)
    case step(StepEvent)
    case context(ContextEvent)
    case sources(SourcesEvent)
    case generating
    case delta(String)
    case done
    
    enum CodingKeys: String, CodingKey {
        case type
        case content
        case number
        case title
        case count
        case elapsed_ms
        case preview
        case context_summary
        case citations
        case text
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        let type = try container.decode(String.self, forKey: .type)
        
        switch type {
        case "plan":
            let content = try container.decode(String.self, forKey: .content)
            self = .plan(content)
            
        case "step":
            let number = try container.decode(Int.self, forKey: .number)
            let title = try container.decode(String.self, forKey: .title)
            let count = try container.decodeIfPresent(Int.self, forKey: .count)
            let elapsedMs = try container.decodeIfPresent(Int.self, forKey: .elapsed_ms)
            let preview = try container.decodeIfPresent([PreviewHit].self, forKey: .preview)
            self = .step(StepEvent(number: number, title: title, count: count, elapsedMs: elapsedMs, preview: preview))
            
        case "context":
            let summary = try container.decode(String.self, forKey: .context_summary)
            self = .context(ContextEvent(summary: summary))
            
        case "sources":
            let citations = try container.decode([Citation].self, forKey: .citations)
            self = .sources(SourcesEvent(citations: citations))
            
        case "generating":
            self = .generating
            
        case "delta":
            let text = try container.decode(String.self, forKey: .text)
            self = .delta(text)
            
        case "done":
            self = .done
            
        default:
            throw DecodingError.dataCorruptedError(
                forKey: .type,
                in: container,
                debugDescription: "Unknown event type: \(type)"
            )
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        switch self {
        case .plan(let content):
            try container.encode("plan", forKey: .type)
            try container.encode(content, forKey: .content)
            
        case .step(let step):
            try container.encode("step", forKey: .type)
            try container.encode(step.number, forKey: .number)
            try container.encode(step.title, forKey: .title)
            if let count = step.count {
                try container.encode(count, forKey: .count)
            }
            if let elapsed = step.elapsedMs {
                try container.encode(elapsed, forKey: .elapsed_ms)
            }
            if let preview = step.preview {
                try container.encode(preview, forKey: .preview)
            }
            
        case .context(let ctx):
            try container.encode("context", forKey: .type)
            try container.encode(ctx.summary, forKey: .context_summary)
            
        case .sources(let src):
            try container.encode("sources", forKey: .type)
            try container.encode(src.citations, forKey: .citations)
            
        case .generating:
            try container.encode("generating", forKey: .type)
            
        case .delta(let text):
            try container.encode("delta", forKey: .type)
            try container.encode(text, forKey: .text)
            
        case .done:
            try container.encode("done", forKey: .type)
        }
    }
}

/// Individual retrieval step event
struct StepEvent: Codable, Identifiable {
    let id = UUID()
    let number: Int
    let title: String
    let count: Int?
    let elapsedMs: Int?
    let preview: [PreviewHit]?
    
    var isComplete: Bool {
        count != nil && elapsedMs != nil
    }
    
    var displayText: String {
        if let count = count, let elapsed = elapsedMs {
            return "(\(count) matches · \(elapsed)ms)"
        }
        return "Loading..."
    }
    
    enum CodingKeys: String, CodingKey {
        case number, title, count
        case elapsedMs = "elapsed_ms"
        case preview
    }
}

/// Preview of a single hit from retrieval
struct PreviewHit: Codable, Identifiable {
    let id = UUID()
    let title: String
    let snippet: String
    
    enum CodingKeys: String, CodingKey {
        case title, snippet
    }
}

/// Context summary event
struct ContextEvent: Codable {
    let summary: String
}

/// Sources with citations
struct SourcesEvent: Codable {
    let citations: [Citation]
}

/// Individual citation/source
struct Citation: Codable, Identifiable, Hashable {
    let id: String
    let type: String  // "DISTILLERY", "REVIEW", "COCKTAIL", "TRIVIA"
    let name: String
    let url: String?
    
    var emoji: String {
        switch type.uppercased() {
        case "DISTILLERY": return "🏭"
        case "REVIEW": return "⭐"
        case "COCKTAIL": return "🍸"
        case "TRIVIA": return "📚"
        default: return "📄"
        }
    }
    
    var displayType: String {
        type.capitalized
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
    static func == (lhs: Citation, rhs: Citation) -> Bool {
        lhs.id == rhs.id
    }
}

// MARK: - SSE Request/Response

/// Request body for bartender chat
struct BartenderChatRequest: Codable {
    let message: String
    let history: [ChatHistoryItem]?
    
    struct ChatHistoryItem: Codable {
        let role: String
        let content: String
    }
}
