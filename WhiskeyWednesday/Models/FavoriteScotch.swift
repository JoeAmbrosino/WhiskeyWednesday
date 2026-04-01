import Foundation

struct FavoriteScotch: Identifiable, Codable {
    var scotchId: String
    var name: String
    var descriptionText: String
    var price: String?
    var currency: String?
    var category: String?
    var dateAdded: Date
    var userUUID: String

    var id: String { "\(userUUID)_\(scotchId)" }

    enum CodingKeys: String, CodingKey {
        case scotchId = "scotch_id"
        case name
        case descriptionText = "description"
        case price
        case currency
        case category
        case dateAdded = "date_added"
        case userUUID = "user_uuid"
    }

    init(from review: ScotchReview, userUUID: String) {
        self.scotchId = review.id
        self.name = review.name
        self.descriptionText = review.description
        self.price = review.price
        self.currency = review.currency
        self.category = review.category?.rawValue
        self.dateAdded = Date()
        self.userUUID = userUUID
    }

    private static let priceFormatter: NumberFormatter = {
        let f = NumberFormatter()
        f.numberStyle = .decimal
        f.maximumFractionDigits = 0
        return f
    }()

    var priceDisplay: String {
        guard let price = price, !price.isEmpty else { return "N/A" }
        let curr = currency ?? ""
        let stripped = price.replacingOccurrences(of: ",", with: "")
        let firstPart = String(stripped.split(separator: "/").first ?? Substring(stripped))
        let numStr = firstPart.trimmingCharacters(in: CharacterSet(charactersIn: "$").union(.whitespaces))
        if let val = Double(numStr), val > 0 {
            let formatted = Self.priceFormatter.string(from: NSNumber(value: val.rounded())) ?? "\(Int(val.rounded()))"
            return "\(curr)\(formatted)"
        }
        return "\(curr)\(price)"
    }
}
