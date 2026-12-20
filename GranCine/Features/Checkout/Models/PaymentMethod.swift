import SwiftUI

enum PaymentMethod: String, CaseIterable, Identifiable, Sendable {
    case applePay
    case pix
    case card

    var id: Self { self }

    var title: String {
        switch self {
        case .applePay: "Apple Pay"
        case .pix: "Pix"
        case .card: "Cartão de crédito"
        }
    }

    var detail: String {
        switch self {
        case .applePay: "Confirme com Face ID"
        case .pix: "Aprovação na hora"
        case .card: "Em até 3× sem juros"
        }
    }

    var symbol: String {
        switch self {
        case .applePay: "apple.logo"
        case .pix: "qrcode"
        case .card: "creditcard.fill"
        }
    }

    var tint: Color {
        switch self {
        case .applePay: .white
        case .pix: .teal
        case .card: .blue
        }
    }

    var iconColor: Color { self == .applePay ? .black : .white }
}
