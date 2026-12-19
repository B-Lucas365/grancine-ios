import simd

enum TheaterLayout {
    static let rows = ["A", "B", "C", "D", "E", "F", "G", "H", "I", "J"]
    static let seatsPerRow = 12
    static let seatGap: Float = 0.95
    static let rowDepth: Float = 1.4
    static let rowRise: Float = 0.42
    static let firstRowZ: Float = 6.5
    static let aisleHalf: Float = 0.8

    static let halfWidth: Float = 8
    static let front: Float = -1
    static let back: Float = firstRowZ + Float(rows.count) * rowDepth + 0.8
    static let height: Float = 11

    static let screen = (width: Float(13), height: Float(5.44), y: Float(4.7), z: Float(-0.9))
    static var screenCenter: SIMD3<Float> { [0, screen.y - 0.15, screen.z] }

    struct Seat: Identifiable, Hashable {
        let id: String
        let row: String
        let number: Int
        let position: SIMD3<Float>
    }

    static func rowZ(_ i: Int) -> Float { firstRowZ + Float(i) * rowDepth }
    static func rowY(_ i: Int) -> Float { Float(i) * rowRise }

    static func seatX(_ n: Int) -> Float {
        let half = seatsPerRow / 2
        let side: Float = n < half ? -1 : 1
        let k = Float(n < half ? half - 1 - n : n - half)
        return side * (aisleHalf + seatGap / 2 + 0.05 + k * seatGap)
    }

    static let seats: [Seat] = rows.enumerated().flatMap { r, row in
        (0..<seatsPerRow).map { n in
            Seat(id: "\(row)\(n + 1)", row: row, number: n + 1, position: [seatX(n), rowY(r), rowZ(r) + 0.12])
        }
    }

    static let seatByID: [String: Seat] = Dictionary(uniqueKeysWithValues: seats.map { ($0.id, $0) })

    static func floorAt(_ z: Float) -> Float {
        let i = Int(((z - (firstRowZ - rowDepth / 2)) / rowDepth).rounded(.down))
        return Float(max(0, min(rows.count - 1, i))) * rowRise
    }

    static func occupied(session: String) -> Set<String> {
        var rand = SeededRandom(session)
        let fill = 0.22 + rand.next() * 0.25
        var out = Set<String>()
        for s in seats {
            let r = Double(rows.firstIndex(of: s.row)!)
            let center = 1 - abs(Double(s.number) - Double(seatsPerRow + 1) / 2) / (Double(seatsPerRow) / 2)
            let depth = sin((r / Double(rows.count - 1)) * .pi * 0.85 + 0.3)
            let p = fill * (0.35 + 0.9 * center * depth)
            if rand.next() < p { out.insert(s.id) }
        }
        return out
    }
}
