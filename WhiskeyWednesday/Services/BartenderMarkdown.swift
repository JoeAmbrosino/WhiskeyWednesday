import SwiftUI

/// Turns the Bartender's text into the same headings, lists, quotes and citations the website shows.
enum BartenderMarkdown {
    enum Block: Equatable {
        case heading(Int, String)
        case item(marker: String, text: String)
        case quote(String)
        case rule
        case paragraph(String)
    }

    static func blocks(_ text: String) -> [Block] {
        var blocks: [Block] = []
        var paragraph: [String] = []
        func endParagraph() {
            if !paragraph.isEmpty { blocks.append(.paragraph(paragraph.joined(separator: "\n"))) }
            paragraph = []
        }
        for raw in text.components(separatedBy: "\n") {
            let line = raw.trimmingCharacters(in: .whitespaces)
            var block: Block?
            if line.isEmpty {
                endParagraph()
                continue
            } else if line == "---" {
                block = .rule
            } else if let match = line.wholeMatch(of: /(#{1,6}) +(.+)/) {
                block = .heading(match.1.count, String(match.2))
            } else if let match = line.wholeMatch(of: /[-*•] +(.+)/) {
                block = .item(marker: "•", text: String(match.1))
            } else if let match = line.wholeMatch(of: /(\d+)\. +(.+)/) {
                block = .item(marker: "\(match.1).", text: String(match.2))
            } else if let match = line.wholeMatch(of: /> ?(.*)/) {
                block = .quote(String(match.1))
            }
            if let block {
                endParagraph()
                blocks.append(block)
            } else {
                paragraph.append(line)
            }
        }
        endParagraph()
        return blocks
    }

    private static let citationLink = "citation:x"

    /// Bold, italics and code, with citations such as [REVIEW: Ardbeg 10] shown as tags.
    static func inline(_ text: String) -> AttributedString {
        let marked = text.replacing(
            /\[((?:COCKTAILS?|DISTILLERY|DISTILLERIES|TRIVIA|REVIEWS?)):\s*([^\]]+)\]/
        ) { match in
            // Punctuation in a name must not be read as formatting
            let name = match.2.replacing(/[\\`*_\[\]<>~&!]/) { "\\\($0.0)" }
            return "[\u{00A0}\(match.1): \(name)\u{00A0}](\(citationLink))"
        }
        let options = AttributedString.MarkdownParsingOptions(
            interpretedSyntax: .inlineOnlyPreservingWhitespace,
            failurePolicy: .returnPartiallyParsedIfPossible
        )
        guard var result = try? AttributedString(markdown: marked, options: options) else {
            return AttributedString(text)
        }
        for (link, range) in result.runs[\.link].map({ ($0.0, $0.1) }) where link != nil {
            // Only the Sources list opens web pages
            result[range].link = nil
            if link?.absoluteString == citationLink {
                result[range].font = .caption
                result[range].foregroundColor = AppTheme.accent
                result[range].backgroundColor = AppTheme.accent.opacity(0.15)
            }
        }
        return result
    }
}

struct BartenderText: View {
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(BartenderMarkdown.blocks(text).enumerated()), id: \.offset) { _, block in
                view(for: block)
            }
        }
        .font(.body)
        .foregroundColor(AppTheme.textPrimary)
        .textSelection(.enabled)
    }

    @ViewBuilder
    private func view(for block: BartenderMarkdown.Block) -> some View {
        switch block {
        case .heading(let level, let text):
            Text(BartenderMarkdown.inline(text))
                .font(level == 1 ? .title3.bold() : .headline)
                .foregroundColor(AppTheme.accent)
                .padding(.top, 4)
        case .item(let marker, let text):
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(marker)
                Text(BartenderMarkdown.inline(text))
            }
        case .quote(let text):
            Text(BartenderMarkdown.inline(text))
                .foregroundColor(AppTheme.textSecondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(AppTheme.accent.opacity(0.07))
                .overlay(alignment: .leading) {
                    Rectangle().fill(AppTheme.accent).frame(width: 3)
                }
        case .rule:
            Rectangle().fill(AppTheme.border).frame(height: 1).padding(.vertical, 4)
        case .paragraph(let text):
            Text(BartenderMarkdown.inline(text))
        }
    }
}
