import Foundation

struct ESSearchResponse: Codable {
    let hits: ESHitsWrapper

    struct ESHitsWrapper: Codable {
        let total: ESTotal
        let hits: [ESHit]
    }

    struct ESTotal: Codable {
        let value: Int
        let relation: String
    }

    struct ESHit: Codable {
        let _id: String
        let _score: Double?
        let _source: ESSource
        let highlight: ESHighlight?
    }

    struct ESSource: Codable {
        let name: String?
        let description: String?
        let price: AnyCodableValue?
        let currency: String?
        let category: String?
        let Price: AnyCodableValue?
        let reviewPoint: Int?
        let standardId: String?

        enum CodingKeys: String, CodingKey {
            case name, description, price, currency, category
            case Price
            case reviewPoint = "review_point"
            case standardId = "standard_id"
        }
    }

    struct ESHighlight: Codable {
        let name: [String]?
        let description: [String]?
    }
}

struct ESCountResponse: Codable {
    let count: Int
}

struct ESFavoritesResponse: Codable {
    let hits: ESFavoritesHitsWrapper

    struct ESFavoritesHitsWrapper: Codable {
        let hits: [ESFavoritesHit]
    }

    struct ESFavoritesHit: Codable {
        let _id: String
        let _source: FavoriteScotch
    }
}

struct ESStandardGetResponse: Decodable {
    let _source: WhiskeyStandard
}

struct ESStandardsResponse: Decodable {
    let hits: Hits

    struct Hits: Decodable {
        let hits: [Hit]
    }

    struct Hit: Decodable {
        let _id: String
        let _source: WhiskeyStandard
    }
}

/// Handles price field being stored as string, int, or double in Elasticsearch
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
