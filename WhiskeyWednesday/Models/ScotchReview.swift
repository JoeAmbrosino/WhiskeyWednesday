import Foundation

struct ScotchReview: Identifiable, Hashable {
    let id: String
    let name: String
    let description: String
    let price: String?
    let currency: String?
    let score: Double?
    var category: WhiskeyCategory?
    var nameHighlight: String?
    var descriptionHighlight: String?

    var priceDisplay: String {
        guard let price = price, !price.isEmpty else { return "N/A" }
        let curr = currency ?? ""
        return "\(curr)\(price)"
    }

    var priceNumeric: Double? {
        guard let price = price else { return nil }
        return Double(price.replacingOccurrences(of: ",", with: ""))
    }
}
