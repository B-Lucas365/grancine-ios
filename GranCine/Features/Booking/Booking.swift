import Foundation
import Observation

@MainActor
@Observable
final class Booking: Hashable {
    struct Seat: Hashable, Sendable {
        let id: String
        let category: SeatCategory
    }

    nonisolated let id = UUID()
    let film: Film
    let showtime: Showtime
    let seats: [Seat]
    var halfPriceCount = 0
    var snacks: [String: Int] = [:]
    var payment: PaymentMethod = .applePay

    init(film: Film, showtime: Showtime, seats: [Seat]) {
        self.film = film
        self.showtime = showtime
        self.seats = seats
    }

    var seatList: String { seats.map(\.id).joined(separator: ", ") }

    var fullPriceCount: Int { seats.count - halfPriceCount }

    var ticketsTotal: Decimal {
        seats.map(\.category.price).sorted().enumerated().reduce(Decimal(0)) { total, entry in
            total + (entry.offset < halfPriceCount ? entry.element / 2 : entry.element)
        }
    }

    var snackLines: [(snack: Snack, quantity: Int)] {
        Snack.menu.compactMap { snack in
            let quantity = snacks[snack.id, default: 0]
            return quantity > 0 ? (snack, quantity) : nil
        }
    }

    var snackCount: Int { snacks.values.reduce(0, +) }

    var snacksTotal: Decimal {
        snackLines.reduce(Decimal(0)) { $0 + $1.snack.price * Decimal($1.quantity) }
    }

    var total: Decimal { ticketsTotal + snacksTotal }

    func quantity(of snack: Snack) -> Int { snacks[snack.id, default: 0] }

    func setQuantity(_ quantity: Int, for snack: Snack) {
        snacks[snack.id] = max(0, min(10, quantity))
    }

    nonisolated static func == (lhs: Booking, rhs: Booking) -> Bool { lhs.id == rhs.id }

    nonisolated func hash(into hasher: inout Hasher) { hasher.combine(id) }
}
