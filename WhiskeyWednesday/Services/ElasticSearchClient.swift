import Foundation

final class ElasticSearchClient: Sendable {
    static let shared = ElasticSearchClient()

    private let baseURL = "https://whiskey.es.us-east-2.aws.elastic-cloud.com"
    private let apiKey = "T3ZUa2Nwc0J1ejF5dkcxZGxxY0g6alpmYW9fSEFURVdhRHBmZkZ4SHZGdw=="
    private let index = "scotch_review"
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

    func allNames() async throws -> [String] {
        let body: [String: Any] = [
            "size": 10000,
            "_source": ["name"],
            "query": ["exists": ["field": "name"]]
        ]
        let data = try await post(path: "/\(index)/_search", body: body)
        let response = try JSONDecoder().decode(ESSearchResponse.self, from: data)
        let names = Set(response.hits.hits.compactMap { $0._source.name })
        return names.sorted()
    }

    // MARK: - Details by Name

    func details(name: String) async throws -> ESSearchResponse {
        let body: [String: Any] = [
            "size": 100,
            "_source": ["name", "description", "price", "currency"],
            "query": ["match_phrase": ["name": name]]
        ]
        let data = try await post(path: "/\(index)/_search", body: body)
        return try JSONDecoder().decode(ESSearchResponse.self, from: data)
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
