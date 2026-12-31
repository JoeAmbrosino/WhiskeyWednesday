import SwiftUI

// MARK: - Bartender View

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
                    // Hero Section with Animated Shaker
                    if viewModel.messages.count <= 1 {
                        VStack(spacing: 16) {
                            AnimatedCocktailShaker()
                                .frame(height: 80)
                            
                            Text("Rusty the Bartender")
                                .font(.title2)
                                .fontWeight(.bold)
                                .foregroundStyle(AppTheme.accentGradient)
                            
                            Text("Your AI whiskey expert")
                                .font(.subheadline)
                                .foregroundColor(AppTheme.textSecondary)
                        }
                        .padding(.top, 32)
                        .padding(.bottom, 16)
                    }
                    
                    ScrollViewReader { proxy in
                        ScrollView {
                            LazyVStack(spacing: 16) {
                                ForEach(viewModel.messages) { message in
                                    ChatBubbleView(
                                        message: message,
                                        onFavoriteTap: { suggestion in
                                            toggleFavorite(suggestion)
                                        }
                                    )
                                    .id(message.id)
                                }
                                
                                // Live streaming view
                                if viewModel.isStreaming {
                                    VStack(alignment: .leading, spacing: 12) {
                                        // Thinking steps panel
                                        if viewModel.showThinkingPanel {
                                            ThinkingStepsPanel(
                                                plan: viewModel.currentPlan,
                                                steps: viewModel.currentThinkingSteps,
                                                contextSummary: viewModel.contextSummary,
                                                isExpanded: viewModel.thinkingPanelExpanded,
                                                onToggle: viewModel.toggleThinkingPanel
                                            )
                                        }
                                        
                                        // Streaming response
                                        if !viewModel.streamingText.isEmpty {
                                            StreamingChatBubbleView(
                                                text: viewModel.streamingText,
                                                citations: viewModel.currentSources,
                                                isComplete: false
                                            )
                                        }
                                        
                                        // Sources panel
                                        if !viewModel.currentSources.isEmpty {
                                            SourcesPanel(
                                                citations: viewModel.currentSources,
                                                isExpanded: viewModel.sourcesPanelExpanded,
                                                onToggle: viewModel.toggleSourcesPanel
                                            )
                                        }
                                    }
                                    .padding(.horizontal)
                                }
                                
                                // Loading indicator (before streaming starts)
                                if viewModel.isLoading && !viewModel.isStreaming {
                                    HStack(spacing: 12) {
                                        AnimatedCocktailShaker()
                                            .frame(height: 40)
                                        Text("Rusty is thinking...")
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
                        .onChange(of: viewModel.streamingText) { _, _ in
                            // Auto-scroll during streaming
                            if viewModel.isStreaming {
                                withAnimation {
                                    proxy.scrollTo("streaming-anchor", anchor: .bottom)
                                }
                            }
                        }
                    }
                    
                    // Quick prompts (only on initial view)
                    if viewModel.messages.count <= 1 {
                        QuickPromptsView(onPromptTap: { prompt in
                            viewModel.sendQuickPrompt(prompt)
                        })
                    }
                    
                    InputBarView(
                        text: $viewModel.currentInput,
                        isLoading: viewModel.isLoading,
                        onSend: {
                            viewModel.sendMessage()
                        }
                    )
                    .focused($isInputFocused)
                    
                    // Invisible anchor for auto-scroll
                    Color.clear.frame(height: 1).id("streaming-anchor")
                }
            }
            .navigationTitle("Rusty the Bartender")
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

private struct ChatBubbleView: View {
    let message: ChatMessage
    let onFavoriteTap: (WhiskeySuggestion) -> Void
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            if message.isUser {
                Spacer(minLength: 60)
            }
            
            VStack(alignment: message.isUser ? .trailing : .leading, spacing: 8) {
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
                
                if let suggestions = message.suggestions, !suggestions.isEmpty {
                    VStack(spacing: 12) {
                        ForEach(suggestions) { suggestion in
                            WhiskeySuggestionCard(
                                suggestion: suggestion,
                                onFavoriteTap: { onFavoriteTap(suggestion) }
                            )
                        }
                    }
                }
                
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

private struct WhiskeySuggestionCard: View {
    let suggestion: WhiskeySuggestion
    let onFavoriteTap: () -> Void
    
    var body: some View {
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
}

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
                    .foregroundColor(
                        text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isLoading
                            ? AppTheme.accent.opacity(0.4)
                            : AppTheme.accent
                    )
            }
            .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isLoading)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(AppTheme.background)
    }
}

// MARK: - About View

struct AboutView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 32) {
                // Hero Section
                VStack(spacing: 16) {
                    Image(systemName: "wineglass.fill")
                        .font(.system(size: 64))
                        .foregroundStyle(AppTheme.accentGradient)
                    
                    Text("Whiskey Wednesday")
                        .font(.largeTitle.bold())
                        .foregroundStyle(AppTheme.accentGradient)
                    
                    Text("Your AI-Powered Whiskey Companion")
                        .font(.headline)
                        .foregroundColor(AppTheme.textSecondary)
                    
                    if let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String {
                        Text("Version \(version)")
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary.opacity(0.6))
                    }
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 20)
                
                // Mission Statement
                VStack(alignment: .leading, spacing: 12) {
                    Text("Our Mission")
                        .font(.title2.bold())
                        .foregroundColor(AppTheme.textPrimary)
                    
                    Text("Whiskey Wednesday empowers whiskey enthusiasts with intelligent search, expert curation, and AI-powered recommendations. Whether you're exploring your first dram or expanding your collection, we help you discover exceptional whiskeys that match your taste and budget.")
                        .font(.body)
                        .foregroundColor(AppTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding()
                .background(AppTheme.cardBackground)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(AppTheme.border, lineWidth: 1)
                )
                
                // Features
                VStack(alignment: .leading, spacing: 16) {
                    Text("Features")
                        .font(.title2.bold())
                        .foregroundColor(AppTheme.textPrimary)
                    
                    FeatureRow(
                        icon: "magnifyingglass",
                        title: "Advanced Search",
                        description: "Semantic search powered by AI embeddings across 4,000+ whiskey reviews with multiple retrieval modes."
                    )
                    
                    FeatureRow(
                        icon: "square.grid.2x2",
                        title: "Browse & Discover",
                        description: "Explore whiskeys by category, region, and style with intelligent filtering."
                    )
                    
                    FeatureRow(
                        icon: "doc.text",
                        title: "Whiskey Standards",
                        description: "Learn about legal definitions from SWA, Irish Technical File, JSLMA, and TTB regulatory authorities."
                    )
                    
                    FeatureRow(
                        icon: "star",
                        title: "Featured Whiskey of the Week",
                        description: "Expert-curated picks highlighting exceptional bottles worth trying."
                    )
                    
                    FeatureRow(
                        icon: "heart.fill",
                        title: "Personal Favorites",
                        description: "Save your favorite whiskeys and sync them across devices."
                    )
                    
                    FeatureRow(
                        icon: "cup.and.saucer.fill",
                        title: "Rusty the Bartender",
                        description: "AI-powered chat assistant using Claude 4.6 Sonnet with retrieval-augmented generation. Ask about flavors, prices, pairings, or cocktails—Rusty grounds every answer in real distillery data, reviews, recipes, and trivia."
                    )
                }
                .padding()
                .background(AppTheme.cardBackground)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(AppTheme.border, lineWidth: 1)
                )
                
                // Data Sources
                VStack(alignment: .leading, spacing: 12) {
                    Text("Data Sources")
                        .font(.title2.bold())
                        .foregroundColor(AppTheme.textPrimary)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        BulletPoint(text: "4,119 scotch reviews from expert tasters")
                        BulletPoint(text: "23 legal whiskey definitions across 4 regulatory authorities")
                        BulletPoint(text: "Distillery database from Wikidata + Wikipedia")
                        BulletPoint(text: "Cocktail recipes from TheCocktailDB")
                        BulletPoint(text: "Whiskey trivia and reference articles")
                    }
                    .font(.body)
                    .foregroundColor(AppTheme.textSecondary)
                }
                .padding()
                .background(AppTheme.cardBackground)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(AppTheme.border, lineWidth: 1)
                )
                
                // Technology Stack
                VStack(alignment: .leading, spacing: 12) {
                    Text("Technology")
                        .font(.title2.bold())
                        .foregroundColor(AppTheme.textPrimary)
                    
                    VStack(alignment: .leading, spacing: 8) {
                        BulletPoint(text: "SwiftUI native iOS app")
                        BulletPoint(text: "Elasticsearch with semantic_text (Jina v5 embeddings)")
                        BulletPoint(text: "ELSER v2 sparse embeddings for hybrid search")
                        BulletPoint(text: "Claude Sonnet for AI chat")
                        BulletPoint(text: "Server-Sent Events (SSE) for real-time streaming")
                        BulletPoint(text: "Cloudflare Workers backend at whiskeyweds.com")
                    }
                    .font(.body)
                    .foregroundColor(AppTheme.textSecondary)
                }
                .padding()
                .background(AppTheme.cardBackground)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(AppTheme.border, lineWidth: 1)
                )
                
                // Responsible Drinking
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(.yellow)
                        Text("Drink Responsibly")
                            .font(.title3.bold())
                            .foregroundColor(AppTheme.textPrimary)
                    }
                    
                    Text("Whiskey Wednesday is an educational platform for whiskey appreciation. Please enjoy whiskey responsibly and in moderation. Never drink and drive.")
                        .font(.body)
                        .foregroundColor(AppTheme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding()
                .background(AppTheme.cardBackground)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(AppTheme.border, lineWidth: 1)
                )
                
                // Links & Contact
                VStack(alignment: .leading, spacing: 12) {
                    Text("Connect")
                        .font(.title2.bold())
                        .foregroundColor(AppTheme.textPrimary)
                    
                    Link(destination: URL(string: "https://whiskeyweds.com")!) {
                        HStack {
                            Image(systemName: "globe")
                            Text("whiskeyweds.com")
                            Spacer()
                            Image(systemName: "arrow.up.forward.square")
                        }
                        .font(.body)
                        .foregroundColor(AppTheme.accent)
                        .padding()
                        .background(AppTheme.background.opacity(0.5))
                        .cornerRadius(8)
                    }
                }
                .padding()
                .background(AppTheme.cardBackground)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(AppTheme.border, lineWidth: 1)
                )
                
                // Copyright
                VStack(spacing: 8) {
                    Text("© 2025 Whiskey Wednesday")
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary.opacity(0.6))
                    
                    Text("Made with 🥃 for whiskey lovers everywhere")
                        .font(.caption2)
                        .foregroundColor(AppTheme.textSecondary.opacity(0.5))
                }
                .frame(maxWidth: .infinity)
                .padding(.top, 16)
            }
            .padding()
        }
        .background(AppTheme.background)
        .navigationTitle("About")
        .navigationBarTitleDisplayMode(.inline)
    }
}

// MARK: - Feature Row

struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundStyle(AppTheme.accentGradient)
                .frame(width: 32)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
                
                Text(description)
                    .font(.subheadline)
                    .foregroundColor(AppTheme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - Bullet Point

struct BulletPoint: View {
    let text: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            Text("•")
                .foregroundColor(AppTheme.accent)
            Text(text)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

// MARK: - Main Content View

struct ContentView: View {
    @EnvironmentObject var authManager: AuthenticationManager
    @EnvironmentObject var favoritesVM: FavoritesViewModel
    @State private var showBartender = false
    
    var body: some View {
        ZStack(alignment: .bottom) {
            // Main tab view
            TabView {
                NavigationStack {
                    SearchView()
                }
                .tabItem {
                    Label("Search", systemImage: "magnifyingglass")
                }

                NavigationStack {
                    BrowseView()
                }
                .tabItem {
                    Label("Browse", systemImage: "list.bullet")
                }

                NavigationStack {
                    StandardsView()
                }
                .tabItem {
                    Label("Standards", systemImage: "book.pages")
                }

                NavigationStack {
                    FavoritesView()
                }
                .tabItem {
                    Label("Favorites", systemImage: "heart.fill")
                }
                
                NavigationStack {
                    ProfileView()
                }
                .tabItem {
                    Label("Profile", systemImage: "person.fill")
                }
            }
            .tint(AppTheme.accent)
            .preferredColorScheme(.dark)
            
            // Floating Bartender Button (like website)
            FloatingBartenderButton(showBartender: $showBartender)
                .padding(.bottom, 60) // Above tab bar
        }
        .sheet(isPresented: $showBartender) {
            BartenderView()
                .environmentObject(authManager)
                .environmentObject(favoritesVM)
        }
        .alert(
            "Remove this favorite?",
            isPresented: Binding(
                get: { favoritesVM.pendingRemoval != nil },
                set: { if !$0 { favoritesVM.pendingRemoval = nil } }
            ),
            presenting: favoritesVM.pendingRemoval
        ) { favorite in
            Button("Remove", role: .destructive) {
                Task { await favoritesVM.remove(favorite, confirmed: true) }
            }
            Button("Cancel", role: .cancel) { }
        } message: { favorite in
            Text("Your tasting notes for \(favorite.name) will be deleted too.")
        }
        .task {
            if let user = authManager.currentUser {
                await favoritesVM.loadFavorites(userUUID: user.id.uuidString)
            }
        }
    }
}

// MARK: - Floating Bartender Button

struct FloatingBartenderButton: View {
    @Binding var showBartender: Bool
    
    var body: some View {
        HStack {
            Spacer()
            
            Button {
                showBartender = true
            } label: {
                HStack(spacing: 8) {
                    Image(systemName: "sparkles")
                        .font(.title3)
                    Text("Ask Bartender")
                        .font(.subheadline.bold())
                }
                .foregroundColor(.white)
                .padding(.horizontal, 20)
                .padding(.vertical, 14)
                .background(
                    Capsule()
                        .fill(AppTheme.accentGradient)
                        .shadow(color: AppTheme.accent.opacity(0.4), radius: 12, x: 0, y: 4)
                )
            }
            .buttonStyle(.plain)
            
            Spacer()
        }
        .padding(.horizontal)
    }
}
