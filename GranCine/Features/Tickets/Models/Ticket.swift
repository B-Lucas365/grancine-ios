import Foundation

struct Ticket: Identifiable, Codable, Hashable, Sendable {
    struct Item: Codable, Hashable, Sendable {
        let name: String
        let symbol: String
        let quantity: Int
    }

    let id: UUID
    let code: String
    let filmTitle: String
    let posterURL: URL?
    let backdropURL: URL?
    let sessionStart: Date
    let room: Int
    let format: String
    let seats: [String]
    let halfPriceCount: Int
    let items: [Item]
    let total: Decimal
    let payment: String
    let purchasedAt: Date

    var isUpcoming: Bool { sessionStart.addingTimeInterval(3 * 3600) > .now }

    var seatList: String { seats.joined(separator: ", ") }

    var ticketSummary: String {
        let full = seats.count - halfPriceCount
        return [
            full > 0 ? (full == 1 ? "1 inteira" : "\(full) inteiras") : nil,
            halfPriceCount > 0 ? (halfPriceCount == 1 ? "1 meia" : "\(halfPriceCount) meias") : nil,
        ].compactMap { $0 }.joined(separator: " · ")
    }

    var qrPayload: String { "GRANCINE|\(code)|\(room)|\(seats.joined(separator: ","))|\(Int(sessionStart.timeIntervalSince1970))" }

    static func makeCode() -> String {
        let alphabet = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
        return String((0..<8).map { _ in alphabet[Int.random(in: alphabet.indices)] })
    }
}

extension Ticket {
    @MainActor
    init(booking: Booking) {
        id = UUID()
        code = Ticket.makeCode()
        filmTitle = booking.film.title
        posterURL = booking.film.posterURL
        backdropURL = booking.film.backdropURL
        sessionStart = booking.showtime.start
        room = booking.showtime.room
        format = booking.showtime.format.rawValue
        seats = booking.seats.map(\.id)
        halfPriceCount = booking.halfPriceCount
        items = booking.snackLines.map { Item(name: $0.snack.name, symbol: $0.snack.symbol, quantity: $0.quantity) }
        total = booking.total
        payment = booking.payment.title
        purchasedAt = .now
    }
}
