import Foundation

struct ScotchReview: Identifiable, Hashable {
    let id: String
    let name: String
    let description: String
    let price: String?
    let currency: String?
    let score: Double?
    var category: WhiskeyCategory?
    var standardId: String?
    var nameHighlight: String?
    var descriptionHighlight: String?

    private static let priceFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = 0
        return f
    }()

    var priceDisplay: String {
        guard let price = price, !price.isEmpty else { return "N/A" }
        let curr = currency ?? ""
        // Extract first numeric segment (handles "35.0", "4500.00", "$15,000 or $60,000/set")
        let stripped = price.replacingOccurrences(of: ",", with: "")
        let firstPart = String(stripped.split(separator: "/").first ?? Substring(stripped))
        let numStr = firstPart.trimmingCharacters(in: CharacterSet(charactersIn: "$").union(.whitespaces))
        if let val = Double(numStr), val > 0 {
            let formatted = Self.priceFormatter.string(from: NSNumber(value: val.rounded())) ?? "\(Int(val.rounded()))"
            return "\(curr)\(formatted)"
        }
        return "\(curr)\(price)"
    }

    var priceNumeric: Double? {
        guard let price = price else { return nil }
        let stripped = price.replacingOccurrences(of: ",", with: "")
        let firstPart = String(stripped.split(separator: "/").first ?? Substring(stripped))
        let numStr = firstPart.trimmingCharacters(in: CharacterSet(charactersIn: "$").union(.whitespaces))
        return Double(numStr)
    }
}
