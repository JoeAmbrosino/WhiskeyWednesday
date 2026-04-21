import SwiftUI

struct BartenderView: View {
    @StateObject private var viewModel = BartenderViewModel()
    @EnvironmentObject var authManager: AuthenticationManager
    @EnvironmentObject var favoritesVM: FavoritesViewModel
    @FocusState private var isInputFocused: Bool
    
    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.background.ignoresSafeArea()
                
                VStack(spacing: 0) {
                    // Chat messages
                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(spacing: 16) {
                                ForEach(viewModel.messages) { message in
                                    ChatBubbleView(
                                        message: message,
                                        onWhiskeyTap: { suggestion in
                                            // Navigate to detail or add to favorites
                                        },
                                        onFavoriteTap: { suggestion in
                                            toggleFavorite(suggestion)
                                        }
                                    )
                                    .id(message.id)
                                }
                                
                                // Loading indicator
                                if viewModel.isLoading {
                                    HStack {
                                        ProgressView()
                                            .tint(AppTheme.accent)
                                        Text("Thinking...")
                                            .font(.caption)
                                            .foregroundColor(AppTheme.textSecondary)
                                    }
                                    .padding()
                                }
                            }
                            .padding()
                        }
                        .onChange(of: viewModel.messages.count) { _, _ in
                            if let lastMessage = viewModel.messages.last {
                                withAnimation {
                                    proxy.scrollTo(lastMessage.id, anchor: .bottom)
                                }
                            }
                        }
                    }
                    
                    // Quick prompts (show when chat is empty or near bottom)
                    if viewModel.messages.count <= 1 {
                        QuickPromptsView(onPromptTap: { prompt in
                            viewModel.sendQuickPrompt(prompt)
                        })
                    }
                    
                    // Input bar
                    InputBarView(
                        text: $viewModel.currentInput,
                        isLoading: viewModel.isLoading,
                        onSend: {
                            viewModel.sendMessage()
                        }
                    )
                    .focused($isInputFocused)
                }
            }
            .navigationTitle("Ask the Bartender")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        viewModel.clearChat()
                    } label: {
                        Image(systemName: "arrow.clockwise")
                            .foregroundColor(AppTheme.accent)
                    }
                }
            }
        }
    }
    
    private func toggleFavorite(_ suggestion: WhiskeySuggestion) {
        guard let user = authManager.currentUser else { return }
        
        // Convert suggestion to ScotchReview
        let review = ScotchReview(
            id: suggestion.id,
            name: suggestion.name,
            description: suggestion.description,
            price: suggestion.price,
            currency: nil,
            score: suggestion.score,
            category: nil
        )
        
        Task {
            await favoritesVM.toggle(review, userUUID: user.id.uuidString)
        }
    }
}

// MARK: - Chat Bubble View

private struct ChatBubbleView: View {
    let message: ChatMessage
    let onWhiskeyTap: (WhiskeySuggestion) -> Void
    let onFavoriteTap: (WhiskeySuggestion) -> Void
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            if message.isUser {
                Spacer(minLength: 60)
            }
            
            VStack(alignment: message.isUser ? .trailing : .leading, spacing: 8) {
                // Message bubble
                Text(message.text)
                    .font(.body)
                    .foregroundColor(message.isUser ? .white : AppTheme.textPrimary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    .background(
                        message.isUser
                            ? AnyShapeStyle(AppTheme.accentGradient)
                            : AnyShapeStyle(AppTheme.cardBackground)
                    )
                    .cornerRadius(16)
                    .overlay(
                        message.isUser ? nil :
                        RoundedRectangle(cornerRadius: 16)
                            .stroke(AppTheme.border, lineWidth: 1)
                    )
                
                // Whiskey suggestions
                if let suggestions = message.suggestions, !suggestions.isEmpty {
                    VStack(spacing: 12) {
                        ForEach(suggestions) { suggestion in
                            WhiskeySuggestionCard(
                                suggestion: suggestion,
                                onTap: { onWhiskeyTap(suggestion) },
                                onFavoriteTap: { onFavoriteTap(suggestion) }
                            )
                        }
                    }
                }
                
                // Timestamp
                Text(message.timestamp, style: .time)
                    .font(.caption2)
                    .foregroundColor(AppTheme.textSecondary.opacity(0.6))
            }
            
            if !message.isUser {
                Spacer(minLength: 60)
            }
        }
    }
}

// MARK: - Whiskey Suggestion Card

private struct WhiskeySuggestionCard: View {
    let suggestion: WhiskeySuggestion
    let onTap: () -> Void
    let onFavoriteTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text(suggestion.name)
                            .font(.subheadline.bold())
                            .foregroundColor(AppTheme.textPrimary)
                        
                        if let price = suggestion.price {
                            Text(price)
                                .font(.caption)
                                .foregroundColor(AppTheme.accent)
                        }
                    }
                    
                    Spacer()
                    
                    if let score = suggestion.score {
                        VStack(spacing: 2) {
                            Text("\(Int(score))")
                                .font(.title3.bold())
                                .foregroundColor(AppTheme.accent)
                            Text("score")
                                .font(.caption2)
                                .foregroundColor(AppTheme.textSecondary)
                        }
                    }
                }
                
                Text(suggestion.reason)
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
                    .italic()
                
                if !suggestion.description.isEmpty {
                    Text(suggestion.description)
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                        .lineLimit(2)
                }
                
                HStack {
                    Spacer()
                    Button(action: onFavoriteTap) {
                        HStack(spacing: 4) {
                            Image(systemName: "heart")
                            Text("Add to Favorites")
                        }
                        .font(.caption)
                        .foregroundColor(AppTheme.accent)
                    }
                }
            }
            .padding()
            .background(AppTheme.background)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(AppTheme.border, lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Quick Prompts View

private struct QuickPromptsView: View {
    let onPromptTap: (BartenderPrompt) -> Void
    
    let columns = [
        GridItem(.flexible()),
        GridItem(.flexible())
    ]
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Try asking...")
                .font(.caption.bold())
                .foregroundColor(AppTheme.textSecondary)
                .padding(.horizontal)
            
            LazyVGrid(columns: columns, spacing: 8) {
                ForEach(BartenderPrompt.allCases, id: \.self) { prompt in
                    Button {
                        onPromptTap(prompt)
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: prompt.icon)
                                .font(.caption)
                            Text(prompt.displayText)
                                .font(.caption)
                        }
                        .foregroundColor(AppTheme.textPrimary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(AppTheme.cardBackground)
                        .cornerRadius(20)
                        .overlay(
                            RoundedRectangle(cornerRadius: 20)
                                .stroke(AppTheme.border, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal)
        }
        .padding(.vertical, 8)
    }
}

// MARK: - Input Bar View

private struct InputBarView: View {
    @Binding var text: String
    let isLoading: Bool
    let onSend: () -> Void
    
    var body: some View {
        HStack(spacing: 12) {
            TextField("Ask about whiskey...", text: $text, axis: .vertical)
                .textFieldStyle(.plain)
                .font(.body)
                .foregroundColor(AppTheme.textPrimary)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(AppTheme.inputBackground)
                .cornerRadius(20)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(AppTheme.border, lineWidth: 1)
                )
                .lineLimit(1...5)
                .onSubmit(onSend)
            
            Button(action: onSend) {
                Image(systemName: "arrow.up.circle.fill")
                    .font(.system(size: 32))
                    .foregroundStyle(
                        text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isLoading
                            ? AppTheme.accent.opacity(0.4)
                            : AppTheme.accentGradient
                    )
            }
            .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isLoading)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(AppTheme.background)
    }
}

#Preview {
    BartenderView()
        .environmentObject(AuthenticationManager())
        .environmentObject(FavoritesViewModel())
}
