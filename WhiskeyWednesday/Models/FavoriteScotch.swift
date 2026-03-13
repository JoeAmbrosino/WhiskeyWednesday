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

    var priceDisplay: String {
        guard let price = price, !price.isEmpty else { return "N/A" }
        let curr = currency ?? ""
        return "\(curr)\(price)"
    }
}
