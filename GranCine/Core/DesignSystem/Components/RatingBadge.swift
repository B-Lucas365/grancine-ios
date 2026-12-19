import SwiftUI

struct RatingBadge: View {
    let rating: String

    var body: some View {
        Text(rating)
            .font(.caption2.weight(.heavy))
            .foregroundStyle(rating == "12" ? .black : .white)
            .frame(minWidth: 18, minHeight: 18)
            .padding(.horizontal, 2)
            .background(color, in: .rect(cornerRadius: 4, style: .continuous))
            .accessibilityLabel(rating == "L" ? "Livre para todos os públicos" : "Não recomendado para menores de \(rating) anos")
    }

    private var color: Color {
        switch rating {
        case "L": Color(hex: 0x0C9447)
        case "10": Color(hex: 0x0F7DC2)
        case "12": Color(hex: 0xF8C411)
        case "14": Color(hex: 0xE67824)
        case "16": Color(hex: 0xDB2827)
        default: Color(hex: 0x1D1815)
        }
    }
}
