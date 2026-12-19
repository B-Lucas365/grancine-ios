import Foundation
import Observation

@MainActor
@Observable
final class SeatMap {
    enum State: Hashable { case available, occupied, selected }

    static let maxSelection = 8

    let layout: TheaterLayout
    let occupied: Set<String>
    private(set) var selected: [String] = []

    init(layout: TheaterLayout, sessionID: String) {
        self.layout = layout
        occupied = Self.simulatedOccupancy(layout: layout, sessionID: sessionID)
    }

    var total: Decimal {
        selected.compactMap(layout.seat).reduce(0) { $0 + SeatCategory.of($1, in: layout).price }
    }

    func state(of id: String) -> State {
        if occupied.contains(id) { return .occupied }
        return selected.contains(id) ? .selected : .available
    }

    @discardableResult
    func toggle(_ id: String) -> Bool {
        guard !occupied.contains(id) else { return false }
        if let index = selected.firstIndex(of: id) {
            selected.remove(at: index)
            return true
        }
        guard selected.count < Self.maxSelection else { return false }
        selected.append(id)
        return true
    }

    func select(_ id: String) {
        if !selected.contains(id) { toggle(id) }
    }

    private static func simulatedOccupancy(layout: TheaterLayout, sessionID: String) -> Set<String> {
        var random = SeededRandom(sessionID)
        let fill = 0.22 + random.next() * 0.25
        let rows = Double(layout.rows.count - 1)
        let half = Double(layout.seatsPerRow) / 2
        return Set(layout.seats.filter { seat in
            let row = Double(layout.rowIndex(of: seat))
            let center = 1 - abs(Double(seat.number) - (half + 0.5)) / half
            let depth = sin((row / rows) * .pi * 0.85 + 0.3)
            return random.next() < fill * (0.35 + 0.9 * center * depth)
        }.map(\.id))
    }
}
