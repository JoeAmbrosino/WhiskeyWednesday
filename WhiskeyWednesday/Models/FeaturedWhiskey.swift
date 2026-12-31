import Foundation

struct FeaturedWhiskey: Identifiable {
    let id: String          // record ID on the website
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

// MARK: - User Info (for admin panel)

struct UserInfo: Identifiable {
    let id: String
    let username: String
    let email: String
    let createdAt: Date
    let lastLogin: Date

    var lastLoginFormatted: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: lastLogin, relativeTo: Date())
    }

    var createdAtFormatted: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .none
        return formatter.string(from: createdAt)
    }
}
