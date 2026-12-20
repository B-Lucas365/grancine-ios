import Foundation
import Observation

@MainActor
@Observable
final class AppNavigation {
    enum Section: Hashable { case films, tickets, search }

    var section: Section = .films
    var ticketsPath: [UUID] = []

    func showTicket(_ id: UUID) {
        section = .tickets
        ticketsPath = [id]
    }
}
