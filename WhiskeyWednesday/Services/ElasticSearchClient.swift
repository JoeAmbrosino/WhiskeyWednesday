import Foundation

final class ElasticSearchClient: Sendable {
    static let shared = ElasticSearchClient()

    private let baseURL = "https://whiskey.es.us-east-2.aws.elastic-cloud.com"
    private let apiKey = "T3ZUa2Nwc0J1ejF5dkcxZGxxY0g6alpmYW9fSEFURVdhRHBmZkZ4SHZGdw=="
    private let index = "scotch_review"
    private let favoritesIndex = "whiskey_favorites"
    private let session: URLSession

    private init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 30
        self.session = URLSession(configuration: config)
    }

    private var authHeaders: [String: String] {
        [
            "Authorization": "ApiKey \(apiKey)",
            "Content-Type": "application/json"
        ]
    }

    // MARK: - Search

    func search(body: [String: Any]) async throws -> ESSearchResponse {
        let data = try await post(path: "/\(index)/_search", body: body)
        return try JSONDecoder().decode(ESSearchResponse.self, from: data)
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

    // MARK: - User Indexing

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
        let response = try JSONDecoder().decode(ESSearchResponse.self, from: data)
        return response.hits.hits.compactMap { hit in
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

    private let featuredIndex = "whiskey_featured"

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
