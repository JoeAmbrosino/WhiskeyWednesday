import SwiftUI

enum AppTheme {
    // Backgrounds
    static let background = Color(hex: "1a1a2e")
    static let cardBackground = Color(hex: "16213e")
    static let inputBackground = Color(hex: "0f0f1a")

    // Borders
    static let border = Color(hex: "3a3a5e")

    // Text
    static let textPrimary = Color(hex: "e8e8e8")
    static let textSecondary = Color(hex: "b8b8b8")

    // Accents
    static let accent = Color(hex: "fca130")
    static let accentRed = Color(hex: "f93e3e")
    static let priceGreen = Color(hex: "49cc90")
    static let linkBlue = Color(hex: "61affe")

    // Category Colors
    static let categoryBourbon = Color(hex: "d4812a")
    static let categoryScotch = Color(hex: "c4913f")
    static let categoryIrish = Color(hex: "5cb85c")
    static let categoryRye = Color(hex: "b8860b")
    static let categoryJapanese = Color(hex: "e06c75")
    static let categoryCanadian = Color(hex: "5bc0de")
    static let categoryTennessee = Color(hex: "9b59b6")
    static let categoryOther = Color(hex: "7f8c8d")

    // Gradients
    static let accentGradient = LinearGradient(
        colors: [accent, accentRed],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

extension Color {
    init(hex: String) {
        let scanner = Scanner(string: hex)
        var hexNumber: UInt64 = 0
        scanner.scanHexInt64(&hexNumber)
        self.init(
            red: Double((hexNumber & 0xFF0000) >> 16) / 255,
            green: Double((hexNumber & 0x00FF00) >> 8) / 255,
            blue: Double(hexNumber & 0x0000FF) / 255
        )
    }
}
