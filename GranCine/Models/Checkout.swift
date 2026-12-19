import Foundation
import Observation

@MainActor
@Observable
final class Checkout {
    static let ticketPrice: Double = 48
    static let maxSeats = 8

    var film: Film?
    var showtime: Showtime?
    var seats: [String] = []

    var ticketsTotal: Double { Double(seats.count) * Self.ticketPrice }

    func start(film: Film, showtime: Showtime) {
        if self.film?.id != film.id || self.showtime != showtime { seats = [] }
        self.film = film
        self.showtime = showtime
    }
}

extension Double {
    var brl: String { formatted(.currency(code: "BRL").locale(Locale(identifier: "pt_BR"))) }
}
