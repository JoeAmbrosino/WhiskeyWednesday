import Foundation

/// Reads the Bartender's answer from the website as it is written.
struct SSEClient {
    var session = URLSession.shared

    func stream(
        url: URL,
        body: Data,
        onEvent: @MainActor (BartenderEvent) -> Void
    ) async throws {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.timeoutInterval = 120
        request.setValue("text/event-stream", forHTTPHeaderField: "Accept")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = body

        let (bytes, response) = try await session.bytes(for: request)
        guard let http = response as? HTTPURLResponse, (200...299).contains(http.statusCode) else {
            throw WhiskeyAPIError.invalidResponse
        }

        var type = ""
        for try await line in bytes.lines {
            if line.hasPrefix("event:") {
                type = line.dropFirst(6).trimmingCharacters(in: .whitespaces)
            } else if line.hasPrefix("data:"),
                      let event = BartenderEvent(type: type, json: String(line.dropFirst(5))) {
                await onEvent(event)
            }
        }
    }
}
