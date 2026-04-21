import SwiftUI

// MARK: - Thinking Steps Panel

struct ThinkingStepsPanel: View {
    let plan: String
    let steps: [StepEvent]
    let contextSummary: String
    let isExpanded: Bool
    let onToggle: () -> Void
    
    var completedCount: Int {
        steps.filter { $0.isComplete }.count
    }
    
    var totalMatches: Int {
        steps.compactMap { $0.count }.reduce(0, +)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            Button(action: onToggle) {
                HStack {
                    Image(systemName: "brain.head.profile")
                        .foregroundColor(AppTheme.accent)
                    
                    Text("Thinking")
                        .font(.headline)
                        .foregroundColor(AppTheme.textPrimary)
                    
                    if !isExpanded && completedCount == steps.count {
                        Text("\(totalMatches) matches grounded")
                            .font(.caption)
                            .foregroundColor(AppTheme.textSecondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(AppTheme.accent.opacity(0.2))
                            .cornerRadius(8)
                    }
                    
                    Spacer()
                    
                    Image(systemName: "chevron.down")
                        .rotationEffect(.degrees(isExpanded ? 0 : -90))
                        .foregroundColor(AppTheme.textSecondary)
                }
            }
            .buttonStyle(PlainButtonStyle())
            
            if isExpanded {
                // Plan text
                if !plan.isEmpty {
                    Text(plan)
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textSecondary)
                        .padding(.vertical, 8)
                }
                
                // Steps
                VStack(spacing: 8) {
                    ForEach(steps) { step in
                        ThinkingStepRow(step: step)
                    }
                }
                
                // Context summary
                if !contextSummary.isEmpty {
                    Text(contextSummary)
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                        .italic()
                        .padding(.top, 8)
                }
            }
        }
        .padding()
        .background(AppTheme.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppTheme.border, lineWidth: 1)
        )
        .animation(.easeInOut(duration: 0.3), value: isExpanded)
    }
}

// MARK: - Thinking Step Row

struct ThinkingStepRow: View {
    let step: StepEvent
    @State private var isExpanded = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Button(action: { withAnimation { isExpanded.toggle() } }) {
                HStack(spacing: 12) {
                    // Status icon
                    if step.isComplete {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.green)
                    } else {
                        ProgressView()
                            .scaleEffect(0.7)
                            .tint(AppTheme.accent)
                    }
                    
                    // Title
                    Text(step.title)
                        .font(.subheadline)
                        .foregroundColor(AppTheme.textPrimary)
                    
                    Spacer()
                    
                    // Metadata
                    Text(step.displayText)
                        .font(.caption)
                        .foregroundColor(AppTheme.textSecondary)
                    
                    // Expand chevron (only if preview available)
                    if step.preview != nil && !step.preview!.isEmpty {
                        Image(systemName: "chevron.down")
                            .font(.caption)
                            .rotationEffect(.degrees(isExpanded ? 0 : -90))
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
            }
            .buttonStyle(PlainButtonStyle())
            
            // Preview hits (expandable)
            if isExpanded, let preview = step.preview, !preview.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(preview.prefix(3)) { hit in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(hit.title)
                                .font(.caption)
                                .fontWeight(.semibold)
                                .foregroundColor(AppTheme.textPrimary)
                            
                            Text(hit.snippet)
                                .font(.caption2)
                                .foregroundColor(AppTheme.textSecondary)
                                .lineLimit(2)
                        }
                        .padding(8)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(AppTheme.background.opacity(0.5))
                        .cornerRadius(6)
                    }
                }
                .padding(.leading, 28)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(.vertical, 6)
    }
}

// MARK: - Sources Panel

struct SourcesPanel: View {
    let citations: [Citation]
    let isExpanded: Bool
    let onToggle: () -> Void
    
    var citationsByType: [String: [Citation]] {
        Dictionary(grouping: citations, by: { $0.type.uppercased() })
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Header
            Button(action: onToggle) {
                HStack {
                    Image(systemName: "doc.text.magnifyingglass")
                        .foregroundColor(AppTheme.accent)
                    
                    Text("Sources (\(citations.count))")
                        .font(.headline)
                        .foregroundColor(AppTheme.textPrimary)
                    
                    Spacer()
                    
                    Image(systemName: "chevron.down")
                        .rotationEffect(.degrees(isExpanded ? 0 : -90))
                        .foregroundColor(AppTheme.textSecondary)
                }
            }
            .buttonStyle(PlainButtonStyle())
            
            if isExpanded {
                VStack(spacing: 16) {
                    ForEach(citationsByType.keys.sorted(), id: \.self) { type in
                        if let typeCitations = citationsByType[type] {
                            VStack(alignment: .leading, spacing: 8) {
                                // Type header
                                HStack {
                                    Text(typeCitations.first?.emoji ?? "📄")
                                    Text(type.capitalized)
                                        .font(.subheadline)
                                        .fontWeight(.semibold)
                                        .foregroundColor(AppTheme.textPrimary)
                                    Spacer()
                                    Text("\(typeCitations.count)")
                                        .font(.caption)
                                        .foregroundColor(AppTheme.textSecondary)
                                        .padding(.horizontal, 6)
                                        .padding(.vertical, 2)
                                        .background(AppTheme.accent.opacity(0.2))
                                        .cornerRadius(4)
                                }
                                
                                // Citations
                                ForEach(typeCitations) { citation in
                                    CitationRow(citation: citation)
                                }
                            }
                        }
                    }
                }
            }
        }
        .padding()
        .background(AppTheme.cardBackground)
        .cornerRadius(12)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(AppTheme.border, lineWidth: 1)
        )
        .animation(.easeInOut(duration: 0.3), value: isExpanded)
    }
}

// MARK: - Citation Row

struct CitationRow: View {
    let citation: Citation
    
    var body: some View {
        HStack(spacing: 8) {
            Text(citation.emoji)
                .font(.caption)
            
            Text(citation.name)
                .font(.caption)
                .foregroundColor(AppTheme.textPrimary)
            
            Spacer()
            
            if let url = citation.url {
                Link(destination: URL(string: url)!) {
                    Image(systemName: "arrow.up.forward.square")
                        .font(.caption)
                        .foregroundColor(AppTheme.accent)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(AppTheme.background.opacity(0.5))
        .cornerRadius(6)
    }
}

// MARK: - Inline Citation View

struct InlineCitationView: View {
    let citation: Citation
    
    var body: some View {
        HStack(spacing: 4) {
            Text(citation.emoji)
                .font(.caption2)
            
            Text("\(citation.type.uppercased()): \(citation.name)")
                .font(.caption2)
                .fontWeight(.medium)
        }
        .foregroundColor(.white)
        .padding(.horizontal, 6)
        .padding(.vertical, 3)
        .background(AppTheme.accent)
        .cornerRadius(4)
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

// MARK: - Enhanced Chat Bubble with Citations

struct StreamingChatBubbleView: View {
    let text: String
    let citations: [Citation]
    let isComplete: Bool
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            // Parse text and insert citation chips
            AttributedTextWithCitations(text: text, citations: citations)
                .font(.body)
                .foregroundColor(AppTheme.textPrimary)
            
            if !isComplete {
                HStack(spacing: 4) {
                    ProgressView()
                        .scaleEffect(0.5)
                    Text("Streaming...")
                        .font(.caption2)
                        .foregroundColor(AppTheme.textSecondary)
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(AppTheme.cardBackground)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(AppTheme.border, lineWidth: 1)
        )
    }
}

// MARK: - Attributed Text with Citations Parser

struct AttributedTextWithCitations: View {
    let text: String
    let citations: [Citation]
    
    var body: some View {
        let parts = parseCitations(from: text)
        
        FlowLayout(spacing: 4) {
            ForEach(Array(parts.enumerated()), id: \.offset) { _, part in
                switch part {
                case .text(let string):
                    Text(string)
                        .foregroundColor(AppTheme.textPrimary)
                case .citation(let citation):
                    InlineCitationView(citation: citation)
                }
            }
        }
    }
    
    enum TextPart {
        case text(String)
        case citation(Citation)
    }
    
    private func parseCitations(from text: String) -> [TextPart] {
        var parts: [TextPart] = []
        var currentText = text
        
        // Regex pattern for [TYPE: Name]
        let pattern = #"\[([A-Z]+):\s*([^\]]+)\]"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else {
            return [.text(text)]
        }
        
        let matches = regex.matches(in: currentText, range: NSRange(currentText.startIndex..., in: currentText))
        
        var lastEndIndex = currentText.startIndex
        
        for match in matches {
            // Text before citation
            if let textRange = Range(match.range, in: currentText) {
                let beforeText = String(currentText[lastEndIndex..<textRange.lowerBound])
                if !beforeText.isEmpty {
                    parts.append(.text(beforeText))
                }
                
                // Extract type and name
                if let typeRange = Range(match.range(at: 1), in: currentText),
                   let nameRange = Range(match.range(at: 2), in: currentText) {
                    let type = String(currentText[typeRange])
                    let name = String(currentText[nameRange])
                    
                    // Find matching citation
                    if let citation = citations.first(where: { $0.type.uppercased() == type && $0.name == name }) {
                        parts.append(.citation(citation))
                    } else {
                        // Fallback: create citation from parsed data
                        let fallbackCitation = Citation(id: UUID().uuidString, type: type, name: name, url: nil)
                        parts.append(.citation(fallbackCitation))
                    }
                }
                
                lastEndIndex = textRange.upperBound
            }
        }
        
        // Remaining text
        let remainingText = String(currentText[lastEndIndex...])
        if !remainingText.isEmpty {
            parts.append(.text(remainingText))
        }
        
        return parts.isEmpty ? [.text(text)] : parts
    }
}

// MARK: - Flow Layout for Inline Citations

struct FlowLayout: Layout {
    var spacing: CGFloat = 8
    
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let result = FlowResult(
            in: proposal.replacingUnspecifiedDimensions().width,
            subviews: subviews,
            spacing: spacing
        )
        return result.size
    }
    
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let result = FlowResult(
            in: bounds.width,
            subviews: subviews,
            spacing: spacing
        )
        for (index, subview) in subviews.enumerated() {
            subview.place(at: CGPoint(x: bounds.minX + result.positions[index].x, y: bounds.minY + result.positions[index].y), proposal: .unspecified)
        }
    }
    
    struct FlowResult {
        var size: CGSize = .zero
        var positions: [CGPoint] = []
        
        init(in maxWidth: CGFloat, subviews: Subviews, spacing: CGFloat) {
            var currentX: CGFloat = 0
            var currentY: CGFloat = 0
            var lineHeight: CGFloat = 0
            
            for subview in subviews {
                let size = subview.sizeThatFits(.unspecified)
                
                if currentX + size.width > maxWidth && currentX > 0 {
                    // New line
                    currentX = 0
                    currentY += lineHeight + spacing
                    lineHeight = 0
                }
                
                positions.append(CGPoint(x: currentX, y: currentY))
                currentX += size.width + spacing
                lineHeight = max(lineHeight, size.height)
            }
            
            self.size = CGSize(width: maxWidth, height: currentY + lineHeight)
        }
    }
}
