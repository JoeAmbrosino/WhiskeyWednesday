import Foundation

// MARK: - Events from the website's Bartender

enum BartenderEvent {
    case plan([ThinkingStep])
    case step(BartenderStepUpdate)
    case sources(BartenderSources)
    case delta(String)
    case error(String)
    case done

    /// Reads one event. Unknown kinds and unreadable data are skipped, as on the website.
    init?(type: String, json: String) {
        let data = Data(json.utf8)
        let decoder = JSONDecoder()
        switch type {
        case "plan":
            struct Plan: Decodable {
                struct Step: Decodable { let id: String; let label: String }
                let steps: [Step]
            }
            guard let plan = try? decoder.decode(Plan.self, from: data) else { return nil }
            self = .plan(plan.steps.map { ThinkingStep(id: $0.id, label: $0.label) })
        case "step":
            guard let step = try? decoder.decode(BartenderStepUpdate.self, from: data) else { return nil }
            self = .step(step)
        case "sources":
            guard let sources = try? decoder.decode(BartenderSources.self, from: data) else { return nil }
            self = .sources(sources)
        case "delta":
            struct Delta: Decodable { let text: String }
            guard let delta = try? decoder.decode(Delta.self, from: data) else { return nil }
            self = .delta(delta.text)
        case "error":
            let error = (try? decoder.decode(APIErrorReply.self, from: data))?.error
            self = .error(error ?? "unknown error")
        case "done":
            self = .done
        default:
            return nil
        }
    }
}

struct BartenderStepUpdate: Decodable {
    struct Hit: Decodable, Equatable {
        let name: String
        let meta: String?
    }

    let id: String
    let status: String
    let count: Int?
    let chars: Int?
    let elapsedMs: Int?
    let preview: [Hit]?

    enum CodingKeys: String, CodingKey {
        case id, status, count, chars, preview
        case elapsedMs = "elapsed_ms"
    }

    /// Such as "4 matches · 0.14s"
    var summary: String {
        var parts: [String] = []
        if let count, id != "generating" {
            parts.append("\(count) \(id == "context" ? "hits" : "matches")")
        }
        if let chars, chars > 0, id == "context" {
            parts.append(String(format: "%.1fk chars", Double(chars) / 1000))
        }
        if let elapsedMs {
            parts.append(String(format: "%.2fs", Double(elapsedMs) / 1000))
        }
        return parts.joined(separator: " · ")
    }
}

/// One line of the Thinking panel
struct ThinkingStep: Identifiable, Equatable {
    enum Status { case pending, done, error }

    let id: String
    let label: String
    var status = Status.pending
    var summary = ""
    var matches = 0
    var hits: [BartenderStepUpdate.Hit] = []

    var icon: String {
        switch id {
        case "cocktails": return "🍸"
        case "distilleries": return "🏭"
        case "trivia": return "📖"
        case "reviews": return "📜"
        case "context": return "🧩"
        case "generating": return "🧠"
        default: return "•"
        }
    }

    mutating func apply(_ update: BartenderStepUpdate) {
        switch update.status {
        case "done": status = .done
        case "error": status = .error
        default: status = .pending
        }
        summary = update.summary
        hits = update.preview ?? []
        matches = ["context", "generating"].contains(id) ? 0 : update.count ?? 0
    }
}

struct BartenderSources: Decodable, Equatable {
    struct Cocktail: Decodable, Equatable {
        let name: String?
        let glass: String?
    }
    struct Distillery: Decodable, Equatable {
        let name: String?
        let country: String?
        let region: String?
        let founded: AnyCodableValue?
        let wikipediaUrl: String?

        enum CodingKeys: String, CodingKey {
            case name, country, region, founded
            case wikipediaUrl = "wikipedia_url"
        }
    }
    struct Trivia: Decodable, Equatable {
        let title: String?
        let category: String?
        let url: String?
    }
    struct Review: Decodable, Equatable {
        let name: String?
        let price: AnyCodableValue?
        let currency: String?
        let reviewPoint: AnyCodableValue?

        enum CodingKeys: String, CodingKey {
            case name, price, currency
            case reviewPoint = "review_point"
        }
    }

    let cocktails: [Cocktail]?
    let distilleries: [Distillery]?
    let trivia: [Trivia]?
    let reviews: [Review]?

    var count: Int {
        (cocktails?.count ?? 0) + (distilleries?.count ?? 0) + (trivia?.count ?? 0) + (reviews?.count ?? 0)
    }
}

// MARK: - Request

struct BartenderChatRequest: Encodable {
    let message: String
    let history: [ChatHistoryItem]

    struct ChatHistoryItem: Encodable {
        let role: String
        let content: String
    }
}
