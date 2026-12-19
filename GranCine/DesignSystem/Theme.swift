import SwiftUI

enum Theme {
    static let ink = Color(hex: 0x000000)
    static let surface = Color(hex: 0x0A0A0B)
    static let elevated = Color(hex: 0x151516)
    static let raised = Color(hex: 0x1D1D1F)
    static let line = Color.white.opacity(0.08)
    static let fg = Color(hex: 0xF5F5F7)
    static let muted = Color(hex: 0x86868B)
    static let accent = Color(hex: 0xF2A33A)
    static let accentSoft = Color(hex: 0xF7C27A)

    static let spring = Animation.spring(response: 0.45, dampingFraction: 0.86)
}

extension Color {
    init(hex: UInt32, opacity: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: opacity
        )
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}
