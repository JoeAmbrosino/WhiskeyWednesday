import Foundation

struct FeaturedWhiskey: Identifiable {
    let id: String          // ES document _id
    let scotchName: String
    let featuredDate: Date
    let setBy: String
    let notes: String?

    /// Human-readable week label, e.g. "Mar 31, 2026"
    var dateLabel: String {
        let f = DateFormatter()
        f.dateStyle = .medium
        f.timeStyle = .none
        return f.string(from: featuredDate)
    }

    /// true if this whiskey was featured within the last 7 days
    var isCurrentWeek: Bool {
        Calendar.current.dateComponents([.day], from: featuredDate, to: Date()).day ?? 99 < 7
    }
}

// MARK: - ES response structs

struct ESFeaturedSource: Decodable {
    let scotchName: String
    let featuredDate: Date
    let setBy: String
    let notes: String?

    enum CodingKeys: String, CodingKey {
        case scotchName  = "scotch_name"
        case featuredDate = "featured_date"
        case setBy       = "set_by"
        case notes
    }
}

struct ESFeaturedResponse: Decodable {
    let hits: Hits

    struct Hits: Decodable {
        let hits: [Hit]
    }

    struct Hit: Decodable {
        let _id: String
        let _source: ESFeaturedSource
    }
}
