import Foundation
import SwiftData

@Model
final class FavoriteScotch {
    var scotchId: String
    var name: String
    var descriptionText: String
    var price: String?
    var currency: String?
    var dateAdded: Date

    init(from review: ScotchReview) {
        self.scotchId = review.id
        self.name = review.name
        self.descriptionText = review.description
        self.price = review.price
        self.currency = review.currency
        self.dateAdded = Date()
    }

    var priceDisplay: String {
        guard let price = price, !price.isEmpty else { return "N/A" }
        let curr = currency ?? ""
        return "\(curr)\(price)"
    }
}
