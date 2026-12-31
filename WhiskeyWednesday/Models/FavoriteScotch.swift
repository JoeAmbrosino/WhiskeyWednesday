import Foundation

struct FavoriteScotch: Identifiable {
    var scotchId: String
    var name: String
    var descriptionText: String
    var price: String?
    var currency: String?
    var category: String?
    var dateAdded: Date
    var userUUID: String
    /// Shared with the website, and deleted along with the favorite.
    var tastingNotes: String?

    var id: String { "\(userUUID)_\(scotchId)" }

    var hasNotes: Bool { !(tastingNotes ?? "").isEmpty }

    init(_ saved: APIFavorite, userUUID: String) {
        self.scotchId = saved.scotchId
        self.name = saved.name
        self.descriptionText = saved.description
        self.price = saved.price?.stringValue
        self.currency = saved.currency
        self.category = saved.category
        self.dateAdded = APIDate.parse(saved.dateAdded)
        self.userUUID = userUUID
        self.tastingNotes = saved.tastingNotes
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
