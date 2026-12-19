import Foundation

struct Film: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let overview: String
    let genres: [String]
    let rating: String?
    let runtime: Int?
    let score: Double?
    let year: Int?
    let posterURL: URL?
    let backdropURL: URL?
    let palette: [UInt32]

    var meta: String {
        var parts: [String] = []
        if let year { parts.append(String(year)) }
        if let runtime { parts.append("\(runtime / 60)h \(runtime % 60)min") }
        if let first = genres.first { parts.append(first) }
        return parts.joined(separator: " · ")
    }
}

struct Showtime: Hashable, Sendable, Identifiable {
    let date: Date
    let time: String
    let format: String
    let room: Int

    var id: String {
        "\(Self.dayKey.string(from: date))-\(time)"
    }

    func sessionID(for film: Film) -> String { "\(film.id)-\(id)" }

    static let dayKey: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()
}

enum Sessions {
    private static let slots = ["13:10", "14:20", "15:45", "17:00", "18:30", "19:40", "21:00", "22:10"]

    static func upcoming(for film: Film, days: Int = 5, now: Date = .now) -> [Date: [Showtime]] {
        let cal = Calendar(identifier: .gregorian)
        let today = cal.startOfDay(for: now)
        var out: [Date: [Showtime]] = [:]
        for d in 0..<days {
            let day = cal.date(byAdding: .day, value: d, to: today)!
            var rand = SeededRandom("\(film.id)-\(Showtime.dayKey.string(from: day))")
            var times = slots.filter { _ in rand.next() < 0.5 }
            if times.count < 3 { times = Array(slots.suffix(3)) }
            out[day] = times.compactMap { time in
                if d == 0, isPast(time, on: day, now: now, cal: cal) { return nil }
                return Showtime(
                    date: day,
                    time: time,
                    format: rand.next() < 0.6 ? "Legendado" : "Dublado",
                    room: 1 + Int(rand.next() * 6)
                )
            }
        }
        return out
    }

    private static func isPast(_ time: String, on day: Date, now: Date, cal: Calendar) -> Bool {
        let p = time.split(separator: ":").compactMap { Int($0) }
        guard p.count == 2, let at = cal.date(bySettingHour: p[0], minute: p[1], second: 0, of: day) else { return false }
        return at < now
    }
}

struct SeededRandom {
    private var a: UInt32

    init(_ seed: String) {
        var h = UInt32(1_779_033_703) ^ UInt32(truncatingIfNeeded: seed.utf16.count)
        for c in seed.utf16 {
            h = (h ^ UInt32(c)) &* 3_432_918_353
            h = (h << 13) | (h >> 19)
        }
        a = h
    }

    mutating func next() -> Double {
        a = a &+ 0x6D2B_79F5
        var t = (a ^ (a >> 15)) &* (1 | a)
        t = (t &+ ((t ^ (t >> 7)) &* (61 | t))) ^ t
        return Double(t ^ (t >> 14)) / 4_294_967_296
    }
}
