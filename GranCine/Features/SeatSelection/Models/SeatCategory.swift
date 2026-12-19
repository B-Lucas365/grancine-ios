import Foundation

enum SeatCategory: Sendable {
    case vip
    case standard

    var title: String { self == .vip ? "VIP" : "Tradicional" }
    var price: Decimal { self == .vip ? 45 : 36 }

    static func of(_ seat: TheaterLayout.Seat, in layout: TheaterLayout) -> SeatCategory {
        let row = layout.rowIndex(of: seat)
        let center = Double(layout.seatsPerRow + 1) / 2
        return (3...7).contains(row) && abs(Double(seat.number) - center) <= 3 ? .vip : .standard
    }
}

struct SeatInsight: Sendable {
    let category: SeatCategory
    let isIdealView: Bool
    let summary: String
    let detail: String

    init(seat: TheaterLayout.Seat, layout: TheaterLayout) {
        category = SeatCategory.of(seat, in: layout)
        let row = layout.rowIndex(of: seat)
        let offCenter = abs(Double(seat.number) - Double(layout.seatsPerRow + 1) / 2)
        isIdealView = (3...7).contains(row) && offCenter <= 2.5
        let distance: String = switch row {
        case 0...2: "Perto da tela"
        case 3...7: "Distância ideal da tela"
        default: "Visão ampla da tela"
        }
        let position = offCenter <= 2.5 ? "Central" : seat.number <= layout.seatsPerRow / 2 ? "Lateral esquerda" : "Lateral direita"
        summary = "\(category.title) · \(position)"
        detail = isIdealView ? "\(distance) · Áudio imersivo" : distance
    }
}

extension Decimal {
    var brl: String { formatted(.currency(code: "BRL").locale(.ptBR)) }
}
