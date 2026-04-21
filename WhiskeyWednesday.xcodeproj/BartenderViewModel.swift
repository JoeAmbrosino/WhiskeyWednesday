import SwiftUI

@MainActor
final class BartenderViewModel: ObservableObject {
    @Published var messages: [ChatMessage] = []
    @Published var currentInput: String = ""
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    
    private let client = ElasticSearchClient.shared
    
    init() {
        // Add welcome message
        addWelcomeMessage()
    }
    
    private func addWelcomeMessage() {
        let welcomeText = """
        👋 Hi! I'm your whiskey bartender.
        
        I can help you find the perfect whiskey based on:
        • Flavor profile (smoky, sweet, spicy, smooth)
        • Price range
        • Whiskey type (bourbon, scotch, rye, etc.)
        • Experience level
        • Occasion (gift, personal, celebration)
        
        What are you looking for today?
        """
        
        let welcome = ChatMessage(
            text: welcomeText,
            isUser: false,
            suggestions: nil
        )
        messages.append(welcome)
    }
    
    func sendMessage(_ text: String? = nil) {
        let messageText = text ?? currentInput.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !messageText.isEmpty else { return }
        
        // Add user message
        let userMessage = ChatMessage(
            text: messageText,
            isUser: true
        )
        messages.append(userMessage)
        
        // Clear input
        currentInput = ""
        
        // Fetch AI response
        Task {
            await fetchBartenderResponse(for: messageText)
        }
    }
    
    private func fetchBartenderResponse(for userMessage: String) async {
        isLoading = true
        errorMessage = nil
        
        do {
            let response = try await client.bartenderChat(
                userMessage: userMessage,
                conversationHistory: messages
            )
            
            let aiMessage = ChatMessage(
                text: response.message,
                isUser: false,
                suggestions: response.suggestions
            )
            
            messages.append(aiMessage)
            
        } catch {
            errorMessage = "Sorry, I couldn't process that. Please try again."
            
            let errorMsg = ChatMessage(
                text: "Sorry, I encountered an error. Please try rephrasing your question.",
                isUser: false
            )
            messages.append(errorMsg)
        }
        
        isLoading = false
    }
    
    func sendQuickPrompt(_ prompt: BartenderPrompt) {
        sendMessage(prompt.rawValue)
    }
    
    func clearChat() {
        messages.removeAll()
        addWelcomeMessage()
    }
}
