import Foundation
import simd

struct TheaterLayout: Decodable, Sendable {
    struct Seat: Decodable, Identifiable, Hashable, Sendable {
        let id: String
        let row: String
        let number: Int
        let position: SIMD3<Float>
    }

    struct Screen: Decodable, Sendable {
        let center: SIMD3<Float>
        let width: Float
        let height: Float
    }

    let rows: [String]
    let seatsPerRow: Int
    let screen: Screen
    let seats: [Seat]

    func seat(_ id: String) -> Seat? { seats.first { $0.id == id } }

    func neighbor(of id: String, offset: Int) -> Seat? {
        guard let seat = seat(id) else { return nil }
        return self.seat("\(seat.row)\(seat.number + offset)")
    }

    func rowIndex(of seat: Seat) -> Int { rows.firstIndex(of: seat.row) ?? 0 }

    static func bundled() throws -> TheaterLayout {
        guard let url = Bundle.main.url(forResource: "layout", withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile)
        }
        return try JSONDecoder().decode(TheaterLayout.self, from: Data(contentsOf: url))
    }
}
