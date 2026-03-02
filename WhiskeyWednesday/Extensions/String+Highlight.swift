import SwiftUI

extension String {
    /// Strips <mark></mark> tags for plain text display
    var strippingMarkTags: String {
        self.replacingOccurrences(of: "<mark>", with: "")
            .replacingOccurrences(of: "</mark>", with: "")
    }

    /// Converts ES highlight with <mark> tags to AttributedString with orange highlights
    var highlightedAttributedString: AttributedString {
        var result = AttributedString()
        let parts = self.components(separatedBy: "<mark>")

        for (i, part) in parts.enumerated() {
            if i == 0 {
                result += AttributedString(part)
            } else {
                let subparts = part.components(separatedBy: "</mark>")
                if subparts.count == 2 {
                    var highlighted = AttributedString(subparts[0])
                    highlighted.backgroundColor = .orange.opacity(0.3)
                    highlighted.foregroundColor = .orange
                    result += highlighted
                    result += AttributedString(subparts[1])
                } else {
                    result += AttributedString(part)
                }
            }
        }
        return result
    }
}
