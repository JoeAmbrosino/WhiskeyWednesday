import SwiftUI

// MARK: - Thinking Panel

/// Shows each search as it runs, then folds up when the answer starts, as on the website.
struct ThinkingPanel: View {
    let steps: [ThinkingStep]
    let isFinished: Bool
    let note: String?
    @State private var isExpanded: Bool

    init(steps: [ThinkingStep], isFinished: Bool, note: String?) {
        self.steps = steps
        self.isFinished = isFinished
        self.note = note
        _isExpanded = State(initialValue: !isFinished)
    }

    private var summary: String {
        if let note { return note }
        let matches = steps.map(\.matches).reduce(0, +)
        return isFinished && matches > 0 ? "\(matches) matches grounded" : ""
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { isExpanded.toggle() }
            } label: {
                HStack(spacing: 8) {
                    Text("🔬 Thinking")
                        .font(.subheadline.weight(.semibold))
                        .foregroundColor(AppTheme.accent)
                    Text(summary)
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                        .lineLimit(1)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.caption)
                        .rotationEffect(.degrees(isExpanded ? 0 : -90))
                        .foregroundColor(AppTheme.textSecondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 10)
                .background(AppTheme.accent.opacity(0.06))
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if isExpanded {
                Rectangle().fill(AppTheme.border).frame(height: 1)
                VStack(spacing: 2) {
                    ForEach(steps) { ThinkingStepRow(step: $0) }
                }
                .padding(.vertical, 6)
            }
        }
        .background(AppTheme.cardBackground)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(RoundedRectangle(cornerRadius: 14).stroke(AppTheme.border, lineWidth: 1))
        .onChange(of: isFinished) { _, finished in
            if finished {
                withAnimation(.easeInOut(duration: 0.2)) { isExpanded = false }
            }
        }
    }
}

private struct ThinkingStepRow: View {
    let step: ThinkingStep
    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Button {
                withAnimation(.easeInOut(duration: 0.15)) { isExpanded.toggle() }
            } label: {
                HStack(spacing: 8) {
                    Text(step.icon).frame(width: 20)
                    status.frame(width: 16)
                    Text(step.label)
                        .foregroundColor(AppTheme.textPrimary)
                        .lineLimit(2)
                    Spacer(minLength: 4)
                    Text(step.summary)
                        .font(.caption2.monospacedDigit())
                        .foregroundColor(AppTheme.textSecondary)
                        .fixedSize()
                    Image(systemName: "chevron.right")
                        .font(.caption2)
                        .rotationEffect(.degrees(isExpanded ? 90 : 0))
                        .foregroundColor(AppTheme.textSecondary)
                        .opacity(step.hits.isEmpty ? 0 : 1)
                }
                .font(.footnote)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .allowsHitTesting(!step.hits.isEmpty)

            if isExpanded {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array(step.hits.enumerated()), id: \.offset) { _, hit in
                        Text("\(Text(hit.name).foregroundColor(AppTheme.textPrimary)) \(Text(hit.meta.map { $0.isEmpty ? "" : "• \($0)" } ?? ""))")
                    }
                }
                .font(.caption)
                .foregroundColor(AppTheme.textSecondary)
                .padding(.leading, 28)
                .overlay(alignment: .leading) {
                    Rectangle().fill(AppTheme.accent.opacity(0.25)).frame(width: 2).padding(.leading, 10)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 5)
    }

    @ViewBuilder
    private var status: some View {
        switch step.status {
        case .pending:
            ProgressView()
                .controlSize(.mini)
                .tint(AppTheme.accent)
                .accessibilityLabel("Working")
        case .done:
            Image(systemName: "checkmark")
                .font(.caption.bold())
                .foregroundColor(AppTheme.priceGreen)
                .accessibilityLabel("Done")
        case .error:
            Image(systemName: "xmark")
                .font(.caption.bold())
                .foregroundColor(AppTheme.accentRed)
                .accessibilityLabel("Failed")
        }
    }
}

// MARK: - Sources Panel

struct SourcesPanel: View {
    let sources: BartenderSources
    @State private var isExpanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation(.easeInOut(duration: 0.2)) { isExpanded.toggle() }
            } label: {
                HStack {
                    Text("🔗 Sources (\(sources.count))")
                        .font(.footnote.weight(.semibold))
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.caption)
                        .rotationEffect(.degrees(isExpanded ? 0 : -90))
                }
                .foregroundColor(AppTheme.accent)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if isExpanded {
                group("Cocktails", sources.cocktails) { row("🍸", $0.name, details: [$0.glass]) }
                group("Distilleries", sources.distilleries) {
                    row("🏭", $0.name, link: $0.wikipediaUrl, details: [$0.country, $0.region, $0.founded?.displayText])
                }
                group("Reference", sources.trivia) { row("📚", $0.title, link: $0.url, details: [$0.category]) }
                group("Reviews", sources.reviews) { review in
                    HStack(alignment: .firstTextBaseline, spacing: 6) {
                        row("🍽", review.name)
                        if let price = review.price?.displayText, !price.isEmpty {
                            Text((review.currency ?? "") + price).foregroundColor(AppTheme.priceGreen)
                        }
                        if let points = review.reviewPoint?.displayText, !points.isEmpty {
                            Text(points).foregroundColor(AppTheme.accent)
                        }
                    }
                }
            }
        }
        .font(.caption)
        .padding(12)
        .background(AppTheme.background.opacity(0.5))
        .cornerRadius(10)
        .overlay(RoundedRectangle(cornerRadius: 10).stroke(AppTheme.border, lineWidth: 1))
    }

    @ViewBuilder
    private func group<Item, Row: View>(
        _ title: String, _ items: [Item]?, @ViewBuilder row: @escaping (Item) -> Row
    ) -> some View {
        if let items, !items.isEmpty {
            VStack(alignment: .leading, spacing: 5) {
                Text(title.uppercased())
                    .font(.caption2)
                    .foregroundColor(AppTheme.textSecondary)
                ForEach(Array(items.enumerated()), id: \.offset) { _, item in row(item) }
            }
        }
    }

    private func row(_ icon: String, _ name: String?, link: String? = nil, details: [String?] = []) -> some View {
        let details = details.compactMap { $0 }.filter { !$0.isEmpty }.map { "· \($0)" }.joined(separator: " ")
        let url = link.flatMap(URL.init(string:)).flatMap { $0.scheme == "https" ? $0 : nil }
        return HStack(alignment: .firstTextBaseline, spacing: 6) {
            Text(icon)
            if let url {
                Link(name ?? "", destination: url).foregroundColor(AppTheme.linkBlue)
            } else {
                Text(name ?? "").foregroundColor(AppTheme.textPrimary)
            }
            if !details.isEmpty {
                Text(details).foregroundColor(AppTheme.textSecondary)
            }
        }
        .multilineTextAlignment(.leading)
    }
}

// MARK: - Animated Cocktail Shaker

struct AnimatedCocktailShaker: View {
    @State private var rotation: Double = -16
    @State private var droplets: [DropletParticle] = []
    @State private var animationTimer: Timer?
    
    var body: some View {
        ZStack {
            // Shaker body - using a combination of shapes to create cocktail shaker
            ZStack {
                // Main shaker body
                RoundedRectangle(cornerRadius: 8)
                    .fill(AppTheme.accentGradient)
                    .frame(width: 40, height: 60)
                
                // Shaker cap/lid
                RoundedRectangle(cornerRadius: 4)
                    .fill(AppTheme.accent.opacity(0.8))
                    .frame(width: 45, height: 15)
                    .offset(y: -32)
                
                // Shaker handle hint
                Circle()
                    .stroke(AppTheme.accent.opacity(0.6), lineWidth: 3)
                    .frame(width: 20, height: 20)
                    .offset(x: 25, y: 5)
                
                // Accent lines
                Rectangle()
                    .fill(.white.opacity(0.3))
                    .frame(width: 35, height: 2)
                    .offset(y: -5)
                
                Rectangle()
                    .fill(.white.opacity(0.3))
                    .frame(width: 35, height: 2)
                    .offset(y: 5)
            }
            .rotationEffect(.degrees(rotation))
            .animation(
                .easeInOut(duration: 0.15)
                .repeatForever(autoreverses: true),
                value: rotation
            )
            
            // Droplets
            ForEach(droplets) { droplet in
                Circle()
                    .fill(AppTheme.accent.opacity(0.7))
                    .frame(width: 6, height: 6)
                    .offset(x: droplet.offset.width, y: droplet.offset.height)
                    .opacity(droplet.opacity)
            }
        }
        .onAppear {
            startShaking()
        }
        .onDisappear {
            stopShaking()
        }
    }
    
    private func startShaking() {
        // Start shake animation
        withAnimation {
            rotation = 16
        }
        
        // Generate droplets periodically
        animationTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in
            generateDroplets()
        }
    }
    
    private func stopShaking() {
        animationTimer?.invalidate()
        animationTimer = nil
    }
    
    private func generateDroplets() {
        // Generate 4 droplets in cardinal directions
        for i in 0..<4 {
            let angle = Double(i) * 90.0 + Double.random(in: -20...20)
            let radians = angle * .pi / 180
            let distance = CGFloat.random(in: 40...60)
            
            let droplet = DropletParticle(
                id: UUID(),
                offset: CGSize.zero,
                opacity: 1.0
            )
            
            droplets.append(droplet)
            
            // Animate droplet flying out
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                if let index = droplets.firstIndex(where: { $0.id == droplet.id }) {
                    withAnimation(.easeOut(duration: 0.6)) {
                        droplets[index].offset = CGSize(
                            width: cos(radians) * distance,
                            height: sin(radians) * distance
                        )
                        droplets[index].opacity = 0
                    }
                }
            }
            
            // Remove droplet after animation
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.65) {
                droplets.removeAll(where: { $0.id == droplet.id })
            }
        }
    }
}

struct DropletParticle: Identifiable {
    let id: UUID
    var offset: CGSize
    var opacity: Double
}
