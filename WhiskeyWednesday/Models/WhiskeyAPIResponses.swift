import Foundation

/// Every website reply can carry an error, sometimes with a normal status code.
struct APIErrorReply: Decodable {
    let error: String?
}

struct APIReviewList: Decodable {
    let results: [APIReview]
    let total: Int?
    let parsedTerms: [String]?

    enum CodingKeys: String, CodingKey {
        case results, total
        case parsedTerms = "parsed_terms"
    }
}

struct APIReview: Decodable {
    let id: String
    let name: String
    let description: String?
    let nameHighlight: String?
    let descriptionHighlight: String?
    let price: AnyCodableValue?
    let priceRaw: AnyCodableValue?
    let currency: String?
    let category: String?
    let score: Double?
    let reviewPoint: Double?
    let standardId: String?

    enum CodingKeys: String, CodingKey {
        case id, name, description, price, currency, category, score
        case nameHighlight = "name_highlight"
        case descriptionHighlight = "description_highlight"
        case priceRaw = "price_raw"
        case reviewPoint = "review_point"
        case standardId = "standard_id"
    }

    var review: ScotchReview {
        let shownPrice = (priceRaw ?? price)?.stringValue
        return ScotchReview(
            id: id,
            name: name,
            description: description ?? "No description",
            price: shownPrice == "N/A" ? nil : shownPrice,
            currency: currency,
            score: reviewPoint ?? score,
            category: category.flatMap { WhiskeyCategory(label: $0) }
                ?? WhiskeyCategory.classify(name: name, description: description ?? ""),
            standardId: standardId,
            nameHighlight: nameHighlight,
            descriptionHighlight: descriptionHighlight
        )
    }
}

struct APINames: Decodable {
    let names: [String]
    let categories: [String: String?]?
}

struct APICount: Decodable {
    let count: Int
}

struct APIStandards: Decodable {
    let standards: [WhiskeyStandard]
}

struct APIAccount: Decodable {
    let uuid: UUID
    let username: String
    let email: String
    let createdAt: String?

    enum CodingKeys: String, CodingKey {
        case uuid, username, email
        case createdAt = "created_at"
    }
}

struct APIFavorites: Decodable {
    let favorites: [APIFavorite]
}

struct APIFavorite: Decodable {
    let scotchId: String
    let name: String
    let description: String
    let price: AnyCodableValue?
    let currency: String?
    let category: String?
    let dateAdded: String?
    let tastingNotes: String?

    enum CodingKeys: String, CodingKey {
        case name, description, price, currency, category
        case scotchId = "scotch_id"
        case dateAdded = "date_added"
        case tastingNotes = "tasting_notes"
    }
}

struct APISavedNotes: Decodable {
    let tastingNotes: String

    enum CodingKeys: String, CodingKey {
        case tastingNotes = "tasting_notes"
    }
}

struct APIFeatured: Decodable {
    let id: String
    let scotchName: String
    let featuredDate: String?
    let setBy: String?
    let notes: String?

    enum CodingKeys: String, CodingKey {
        case id, notes
        case scotchName = "scotch_name"
        case featuredDate = "featured_date"
        case setBy = "set_by"
    }

    var featured: FeaturedWhiskey {
        FeaturedWhiskey(id: id, scotchName: scotchName, featuredDate: APIDate.parse(featuredDate),
                        setBy: setBy ?? "", notes: notes)
    }
}

struct APICurrentFeatured: Decodable {
    let featured: APIFeatured?
}

struct APIFeaturedHistory: Decodable {
    let history: [APIFeatured]
}

struct APIUsers: Decodable {
    let users: [APIUser]
}

struct APIUser: Decodable {
    let uuid: String
    let username: String?
    let email: String?
    let createdAt: String?
    let lastLogin: String?

    enum CodingKeys: String, CodingKey {
        case uuid, username, email
        case createdAt = "created_at"
        case lastLogin = "last_login"
    }
}

enum APIDate {
    /// Dates come with or without fractions of a second.
    static func parse(_ text: String?) -> Date {
        guard let text else { return .distantPast }
        return (try? Date(text, strategy: .iso8601))
            ?? (try? Date(text, strategy: Date.ISO8601FormatStyle(includingFractionalSeconds: true)))
            ?? .distantPast
    }
}

/// Handles price field being stored as string, int, or double by the website
enum AnyCodableValue: Codable, Hashable {
    case string(String)
    case int(Int)
    case double(Double)

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let s = try? container.decode(String.self) {
            self = .string(s)
            return
        }
        if let d = try? container.decode(Double.self) {
            self = .double(d)
            return
        }
        if let i = try? container.decode(Int.self) {
            self = .int(i)
            return
        }
        throw DecodingError.typeMismatch(
            AnyCodableValue.self,
            .init(codingPath: decoder.codingPath, debugDescription: "Unsupported type")
        )
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        switch self {
        case .string(let s): try container.encode(s)
        case .int(let i): try container.encode(i)
        case .double(let d): try container.encode(d)
        }
    }

    var stringValue: String {
        switch self {
        case .string(let s): return s
        case .int(let i): return String(i)
        case .double(let d): return String(d)
        }
    }
}

extension AnyCodableValue {
    /// Whole numbers without decimals, so 2003 rather than 2003.0
    var displayText: String {
        guard let number = Double(stringValue), let whole = Int(exactly: number) else { return stringValue }
        return String(whole)
    }
}
