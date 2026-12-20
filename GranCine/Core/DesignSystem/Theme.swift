import SwiftUI
import UIKit

enum Theme {
    static let accent = Color(hex: 0xF2A33A)
    static let raised = Color(hex: 0x1D1D1F)
    static let hairline = Color.white.opacity(0.08)

    enum Seat {
        static let available = UIColor(red: 0.47, green: 0.52, blue: 0.84, alpha: 1)
        static let occupied = UIColor(red: 0.21, green: 0.21, blue: 0.24, alpha: 1)
        static let selected = UIColor(red: 1.0, green: 0.68, blue: 0.27, alpha: 1)
    }
}
