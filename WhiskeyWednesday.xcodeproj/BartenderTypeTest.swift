import Foundation

// MARK: - Bartender Type Test
// This file tests if BartenderModels types are accessible

struct BartenderTypeTest {
    // If this compiles, the types are working
    func testTypes() {
        let _ = ChatMessage(text: "test", isUser: true)
        let _ = WhiskeySuggestion(
            id: "1",
            name: "Test",
            description: "Test",
            price: nil,
            score: nil,
            reason: "Test"
        )
        let _ = BartenderResponse(message: "test", suggestions: [])
        let _ = BartenderPrompt.smoothBourbon
    }
}
