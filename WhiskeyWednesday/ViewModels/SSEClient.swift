import Foundation

/// Actor-based SSE client for handling Server-Sent Events from the bartender
actor SSEClient {
    private var dataTask: URLSessionDataTask?
    private let session: URLSession
    
    init() {
        let config = URLSessionConfiguration.default
        config.timeoutIntervalForRequest = 300  // 5 minutes for long streaming
        config.httpAdditionalHeaders = ["Accept": "text/event-stream"]
        self.session = URLSession(configuration: config)
    }
    
    /// Connect to SSE endpoint and stream events
    /// - Parameters:
    ///   - url: The endpoint URL
    ///   - method: HTTP method (default: POST)
    ///   - body: Request body data
    ///   - onEvent: Callback for each parsed event
    func connect(
        url: URL,
        method: String = "POST",
        body: Data?,
        onEvent: @escaping @Sendable (BartenderSSEEvent) -> Void
    ) async throws {
        // Cancel any existing connection
        await cancel()
        
        // Use the simpler connectStream implementation
        try await connectStream(url: url, method: method, body: body, onEvent: onEvent)
    }
    
    /// Cancel the current SSE connection
    func cancel() {
        dataTask?.cancel()
        dataTask = nil
    }
    
    private func setTask(_ task: URLSessionDataTask) {
        self.dataTask = task
    }
}

// MARK: - URLSession-based SSE Implementation

extension SSEClient {
    /// Simpler implementation using AsyncBytes
    func connectStream(
        url: URL,
        method: String = "POST",
        body: Data?,
        onEvent: @escaping @Sendable (BartenderSSEEvent) -> Void
    ) async throws {
        var request = URLRequest(url: url)
        request.httpMethod = method
        request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body
        
        print("🌐 SSEClient: Sending \(method) request to \(url)")
        
        let (bytes, response) = try await session.bytes(for: request)
        
        print("📡 SSEClient: Response received")
        
        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            print("❌ SSEClient: Invalid response - status code: \((response as? HTTPURLResponse)?.statusCode ?? -1)")
            throw SSEError.invalidResponse
        }
        
        print("✅ SSEClient: Valid response, starting to read stream...")
        
        var buffer = ""
        let decoder = JSONDecoder()
        var eventCount = 0
        var currentEventType: String?
        
        for try await byte in bytes {
            let char = Character(UnicodeScalar(byte))
            buffer.append(char)
            
            // Process complete lines
            if char == "\n" {
                let line = buffer.trimmingCharacters(in: .whitespacesAndNewlines)
                buffer = ""
                
                // Empty line means end of event
                if line.isEmpty {
                    currentEventType = nil
                    continue
                }
                
                // Parse event type line: "event: step"
                if line.hasPrefix("event: ") {
                    currentEventType = String(line.dropFirst(7))
                    continue
                }
                
                // Parse data line: "data: {json}"
                guard line.hasPrefix("data: ") else { continue }
                
                let jsonString = String(line.dropFirst(6))
                guard !jsonString.isEmpty, jsonString != "{}" else {
                    if currentEventType == "done" {
                        print("🏁 SSEClient: Received DONE event")
                    }
                    continue
                }
                
                guard let jsonData = jsonString.data(using: .utf8) else { continue }
                
                do {
                    // Convert backend SSE format to our BartenderSSEEvent format
                    let event = try parseBackendEvent(type: currentEventType, jsonData: jsonData, decoder: decoder)
                    if let event = event {
                        eventCount += 1
                        print("📦 SSEClient: Event #\(eventCount) decoded - type: \(currentEventType ?? "unknown")")
                        onEvent(event)
                    }
                } catch {
                    print("⚠️ SSEClient: Failed to decode SSE event: \(error)")
                    print("   Event type: \(currentEventType ?? "unknown")")
                    print("   Raw JSON: \(jsonString)")
                }
            }
        }
        
        print("🏁 SSEClient: Stream ended. Total events: \(eventCount)")
    }
    
    /// Parse backend SSE event format into BartenderSSEEvent
    private func parseBackendEvent(type: String?, jsonData: Data, decoder: JSONDecoder) throws -> BartenderSSEEvent? {
        guard let type = type else { return nil }
        
        switch type {
        case "plan":
            // Backend sends: {"steps": [...]}
            // We need: plan(String) - just use a generic message
            return .plan("Searching whiskey databases...")
            
        case "step":
            // Backend sends: {"id": "cocktails", "status": "done", "count": 5, "preview": [...], "elapsed_ms": 280}
            struct BackendStep: Codable {
                let id: String
                let status: String
                let count: Int?
                let preview: [BackendPreview]?
                let elapsed_ms: Int?
                let chars: Int?
            }
            struct BackendPreview: Codable {
                let name: String
                let meta: String
            }
            
            let backendStep = try decoder.decode(BackendStep.self, from: jsonData)
            
            // Map backend step ID to our step number
            let stepMapping: [String: (Int, String)] = [
                "cocktails": (1, "Cocktails"),
                "distilleries": (2, "Distilleries"),
                "trivia": (3, "Trivia"),
                "reviews": (4, "Reviews"),
                "context": (5, "Context"),
                "generating": (6, "Generating")
            ]
            
            guard let (number, title) = stepMapping[backendStep.id] else { return nil }
            
            let preview = backendStep.preview?.map { p in
                PreviewHit(title: p.name, snippet: p.meta)
            }
            
            return .step(StepEvent(
                number: number,
                title: title,
                count: backendStep.count,
                elapsedMs: backendStep.elapsed_ms,
                preview: preview
            ))
            
        case "sources":
            // Backend sends complex sources object - parse citations from it
            struct BackendSources: Codable {
                let cocktails: [BackendCocktail]?
                let distilleries: [BackendDistillery]?
                let trivia: [BackendTrivia]?
                let reviews: [BackendReview]?
            }
            struct BackendCocktail: Codable {
                let name: String
                let glass: String?
            }
            struct BackendDistillery: Codable {
                let name: String
                let country: String?
                let wikipedia_url: String?
            }
            struct BackendTrivia: Codable {
                let title: String
                let url: String?
            }
            struct BackendReview: Codable {
                let name: String
            }
            
            let sources = try decoder.decode(BackendSources.self, from: jsonData)
            var citations: [Citation] = []
            
            // Convert to citations
            if let cocktails = sources.cocktails {
                citations += cocktails.map { Citation(id: UUID().uuidString, type: "COCKTAIL", name: $0.name, url: nil) }
            }
            if let distilleries = sources.distilleries {
                citations += distilleries.map { Citation(id: UUID().uuidString, type: "DISTILLERY", name: $0.name, url: $0.wikipedia_url) }
            }
            if let trivia = sources.trivia {
                citations += trivia.map { Citation(id: UUID().uuidString, type: "TRIVIA", name: $0.title, url: $0.url) }
            }
            if let reviews = sources.reviews {
                citations += reviews.map { Citation(id: UUID().uuidString, type: "REVIEW", name: $0.name, url: nil) }
            }
            
            return .sources(SourcesEvent(citations: citations))
            
        case "delta":
            // Backend sends: {"text": "..."}
            struct BackendDelta: Codable {
                let text: String
            }
            let delta = try decoder.decode(BackendDelta.self, from: jsonData)
            return .delta(delta.text)
            
        case "done":
            return .done
            
        default:
            print("⚠️ Unknown event type: \(type)")
            return nil
        }
    }
}

// MARK: - Errors

enum SSEError: LocalizedError {
    case invalidResponse
    case connectionFailed
    case decodingFailed(String)
    
    var errorDescription: String? {
        switch self {
        case .invalidResponse:
            return "Invalid server response"
        case .connectionFailed:
            return "Failed to connect to server"
        case .decodingFailed(let message):
            return "Failed to decode event: \(message)"
        }
    }
}
