import SwiftUI

struct AboutView: View {
    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 32) {
                    // Header
                    VStack(spacing: 16) {
                        Image(systemName: "wineglass.fill")
                            .font(.system(size: 64))
                            .foregroundStyle(AppTheme.accentGradient)
                        
                        Text("Whiskey Wednesday")
                            .font(.largeTitle.bold())
                            .foregroundColor(AppTheme.textPrimary)
                        
                        Text("Your Personal Whiskey Guide")
                            .font(.headline)
                            .foregroundColor(AppTheme.textSecondary)
                        
                        if let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String,
                           let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String {
                            Text("Version \(version) (\(build))")
                                .font(.caption)
                                .foregroundColor(AppTheme.textSecondary.opacity(0.6))
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 20)
                    
                    // Mission
                    AboutSection(
                        title: "Our Mission",
                        icon: "flag.fill",
                        content: """
                        Whiskey Wednesday makes discovering exceptional whiskey simple and enjoyable. \
                        We aggregate expert reviews, provide AI-powered recommendations, and help you \
                        explore the world of whiskey—whether you're a seasoned connoisseur or just beginning your journey.
                        """
                    )
                    
                    // Features
                    AboutSection(
                        title: "Features",
                        icon: "star.fill"
                    ) {
                        VStack(alignment: .leading, spacing: 12) {
                            FeatureRow(icon: "magnifyingglass", title: "Smart Search", description: "Search thousands of expert whiskey reviews")
                            FeatureRow(icon: "camera.viewfinder", title: "Bottle Scanning", description: "Scan labels with AI-powered OCR")
                            FeatureRow(icon: "sparkles", title: "AI Bartender", description: "Get personalized recommendations")
                            FeatureRow(icon: "heart.fill", title: "Favorites", description: "Save and organize your collection")
                            FeatureRow(icon: "square.grid.2x2", title: "Browse Categories", description: "Explore by whiskey type")
                            FeatureRow(icon: "star.circle.fill", title: "Weekly Featured", description: "Discover hand-picked selections")
                        }
                    }
                    
                    // Data Sources
                    AboutSection(
                        title: "Data Sources",
                        icon: "server.rack",
                        content: """
                        Our whiskey database aggregates reviews from trusted sources and experts in the industry. \
                        All content is provided for informational and educational purposes.
                        """
                    )
                    
                    // Technology
                    AboutSection(
                        title: "Technology",
                        icon: "cpu"
                    ) {
                        VStack(alignment: .leading, spacing: 8) {
                            TechRow(title: "Elasticsearch", description: "Powering our search engine")
                            TechRow(title: "Vision Framework", description: "On-device OCR for bottle scanning")
                            TechRow(title: "Swift & SwiftUI", description: "Native iOS experience")
                            TechRow(title: "SwiftData", description: "Local data persistence")
                        }
                    }
                    
                    // Responsible Drinking
                    AboutSection(
                        title: "Responsible Drinking",
                        icon: "exclamationmark.shield.fill",
                        accentColor: AppTheme.accentRed
                    ) {
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Please drink responsibly.")
                                .font(.subheadline.bold())
                                .foregroundColor(AppTheme.textPrimary)
                            
                            Text("""
                            • This app is for informational purposes only
                            • We do not sell or deliver alcohol
                            • Must be of legal drinking age in your region
                            • Never drink and drive
                            • Enjoy whiskey in moderation
                            """)
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                        }
                    }
                    
                    // Contact & Links
                    AboutSection(
                        title: "Contact & Support",
                        icon: "envelope.fill"
                    ) {
                        VStack(spacing: 12) {
                            LinkButton(
                                title: "Website",
                                icon: "safari",
                                url: "https://whiskeyweds.com"
                            )
                            
                            LinkButton(
                                title: "Privacy Policy",
                                icon: "hand.raised.fill",
                                url: "https://whiskeyweds.com/privacy"
                            )
                            
                            LinkButton(
                                title: "Terms of Service",
                                icon: "doc.text.fill",
                                url: "https://whiskeyweds.com/terms"
                            )
                            
                            LinkButton(
                                title: "Support",
                                icon: "questionmark.circle.fill",
                                url: "https://whiskeyweds.com/support"
                            )
                        }
                    }
                    
                    // Footer
                    VStack(spacing: 8) {
                        Text("Made with passion for whiskey enthusiasts")
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary.opacity(0.6))
                        
                        Text("© 2025 Whiskey Wednesday")
                            .font(.caption2)
                            .foregroundColor(AppTheme.textSecondary.opacity(0.4))
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                }
                .padding()
            }
            .background(AppTheme.background)
            .navigationTitle("About")
            .navigationBarTitleDisplayMode(.large)
        }
    }
}

// MARK: - About Section

private struct AboutSection<Content: View>: View {
    let title: String
    let icon: String
    var accentColor: Color = AppTheme.accent
    @ViewBuilder let content: () -> Content
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: icon)
                    .foregroundColor(accentColor)
                Text(title)
                    .font(.headline)
                    .foregroundColor(AppTheme.textPrimary)
            }
            
            content()
        }
        .padding(16)
        .background(AppTheme.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppTheme.border, lineWidth: 1)
        )
    }
}

// Text-only variant
extension AboutSection where Content == Text {
    init(title: String, icon: String, accentColor: Color = AppTheme.accent, content: String) {
        self.title = title
        self.icon = icon
        self.accentColor = accentColor
        self.content = {
            Text(content)
                .font(.subheadline)
                .foregroundColor(AppTheme.textSecondary)
        }
    }
}

// MARK: - Feature Row

private struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(AppTheme.accent)
                .frame(width: 24)
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.subheadline.bold())
                    .foregroundColor(AppTheme.textPrimary)
                
                Text(description)
                    .font(.caption)
                    .foregroundColor(AppTheme.textSecondary)
            }
        }
    }
}

// MARK: - Tech Row

private struct TechRow: View {
    let title: String
    let description: String
    
    var body: some View {
        HStack {
            Text(title)
                .font(.caption.bold())
                .foregroundColor(AppTheme.textPrimary)
            
            Spacer()
            
            Text(description)
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
        }
    }
}

// MARK: - Link Button

private struct LinkButton: View {
    let title: String
    let icon: String
    let url: String
    
    var body: some View {
        if let link = URL(string: url) {
            Link(destination: link) {
                HStack {
                    Image(systemName: icon)
                    Text(title)
                    Spacer()
                    Image(systemName: "arrow.up.right")
                        .font(.caption)
                }
                .font(.subheadline)
                .foregroundColor(AppTheme.accent)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(AppTheme.background)
                .cornerRadius(8)
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .stroke(AppTheme.border, lineWidth: 1)
                )
            }
        }
    }
}

#Preview {
    AboutView()
}
