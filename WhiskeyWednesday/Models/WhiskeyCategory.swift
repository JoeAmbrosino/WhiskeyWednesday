import SwiftUI

enum WhiskeyCategory: String, CaseIterable, Codable, Hashable {
    case bourbon
    case scotch
    case irish
    case rye
    case japanese
    case canadian
    case tennessee
    case other

    var displayName: String {
        switch self {
        case .bourbon: return "Bourbon"
        case .scotch: return "Scotch"
        case .irish: return "Irish"
        case .rye: return "Rye"
        case .japanese: return "Japanese"
        case .canadian: return "Canadian"
        case .tennessee: return "Tennessee"
        case .other: return "Other"
        }
    }

    var icon: String {
        switch self {
        case .bourbon: return "flame"
        case .scotch: return "mountain.2"
        case .irish: return "leaf"
        case .rye: return "grain"
        case .japanese: return "sparkles"
        case .canadian: return "snowflake"
        case .tennessee: return "music.note"
        case .other: return "wineglass"
        }
    }

    var color: Color {
        switch self {
        case .bourbon: return AppTheme.categoryBourbon
        case .scotch: return AppTheme.categoryScotch
        case .irish: return AppTheme.categoryIrish
        case .rye: return AppTheme.categoryRye
        case .japanese: return AppTheme.categoryJapanese
        case .canadian: return AppTheme.categoryCanadian
        case .tennessee: return AppTheme.categoryTennessee
        case .other: return AppTheme.categoryOther
        }
    }

    /// Reads the website's category, such as "bourbon" or "Single Malt Scotch".
    init?(label: String) {
        let label = label.lowercased()
        if let exact = WhiskeyCategory(rawValue: label) {
            self = exact
        } else if label.contains("scotch") || label == "single grain whisky" {
            self = .scotch
        } else {
            return nil
        }
    }

    static func classify(name: String, description: String = "") -> WhiskeyCategory {
        let text = "\(name) \(description)".lowercased()

        // Tennessee check before bourbon (Jack Daniel's is Tennessee whiskey)
        if text.contains("tennessee") || text.contains("jack daniel") || text.contains("george dickel") {
            return .tennessee
        }

        // Bourbon
        if text.contains("bourbon") || text.contains("maker's mark") || text.contains("makers mark") ||
           text.contains("wild turkey") || text.contains("woodford") || text.contains("buffalo trace") ||
           text.contains("eagle rare") || text.contains("bulleit bourbon") || text.contains("knob creek") ||
           text.contains("jim beam") || text.contains("four roses") || text.contains("elijah craig") ||
           text.contains("blanton") || text.contains("basil hayden") || text.contains("kentucky straight") {
            return .bourbon
        }

        // Rye
        if text.contains("rye whiskey") || text.contains("rye whisky") ||
           (text.contains("rye") && (text.contains("straight") || text.contains("sazerac") || text.contains("rittenhouse"))) {
            return .rye
        }

        // Irish
        if text.contains("irish") || text.contains("jameson") || text.contains("bushmills") ||
           text.contains("redbreast") || text.contains("tullamore") || text.contains("connemara") ||
           text.contains("green spot") || text.contains("powers") || text.contains("teeling") {
            return .irish
        }

        // Japanese
        if text.contains("japanese") || text.contains("yamazaki") || text.contains("hakushu") ||
           text.contains("hibiki") || text.contains("nikka") || text.contains("suntory") ||
           text.contains("taketsuru") || text.contains("ichiro") || text.contains("chichibu") {
            return .japanese
        }

        // Canadian
        if text.contains("canadian") || text.contains("crown royal") || text.contains("canadian club") {
            return .canadian
        }

        // Scotch indicators
        if text.contains("scotch") || text.contains("highland") || text.contains("islay") ||
           text.contains("speyside") || text.contains("lowland") || text.contains("campbeltown") ||
           text.contains("single malt") || text.contains("blended malt") || text.contains("scotland") {
            return .scotch
        }

        // Default to other — index now covers multiple whiskey origins
        return .other
    }
}
