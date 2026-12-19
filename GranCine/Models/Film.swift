import Foundation

struct CastMember: Hashable, Sendable, Identifiable {
    let id: Int
    let name: String
    let character: String
    let photoURL: URL?
}

struct Film: Identifiable, Hashable, Sendable {
    let id: String
    var title: String
    var overview: String
    var tagline: String?
    var genres: [String]
    var certification: String?
    var runtime: Int?
    var score: Double?
    var releaseDate: Date?
    var posterURL: URL?
    var backdropURL: URL?
    var logoURL: URL?
    var cast: [CastMember] = []
    var director: String?
    var trailerKey: String?
    var isDetailed = false

    var year: Int? { releaseDate.map { Calendar.current.component(.year, from: $0) } }

    var duration: String? {
        guard let runtime, runtime > 0 else { return nil }
        return runtime >= 60 ? "\(runtime / 60)h \(runtime % 60)min" : "\(runtime)min"
    }

    var meta: String {
        [genres.prefix(2).joined(separator: ", "), year.map(String.init), duration]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
    }

    var trailerURL: URL? { trailerKey.flatMap { URL(string: "https://www.youtube.com/watch?v=\($0)") } }
    var pageURL: URL? { id.hasPrefix("tmdb-") ? URL(string: "https://www.themoviedb.org/movie/\(id.dropFirst(5))") : nil }
}

struct Showtime: Hashable, Sendable, Identifiable {
    let date: Date
    let time: String
    let format: String
    let room: Int

    var id: String { "\(Showtime.dayKey.string(from: date))-\(time)" }

    func sessionID(for film: Film) -> String { "\(film.id)-\(id)" }

    var dayLabel: String {
        if Calendar.current.isDateInToday(date) { return "Hoje" }
        if Calendar.current.isDateInTomorrow(date) { return "Amanhã" }
        return date.formatted(.dateTime.weekday(.wide).day().month(.abbreviated).locale(.ptBR)).capitalized
    }

    static let dayKey: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()
}

extension Locale {
    static let ptBR = Locale(identifier: "pt_BR")
}

enum Sessions {
    private static let slots = ["13:10", "14:20", "15:45", "17:00", "18:30", "19:40", "21:00", "22:10"]

    static func upcoming(for film: Film, days: Int = 6, now: Date = .now) -> [(day: Date, showtimes: [Showtime])] {
        let cal = Calendar(identifier: .gregorian)
        let today = cal.startOfDay(for: now)
        return (0..<days).compactMap { d in
            let day = cal.date(byAdding: .day, value: d, to: today)!
            var rand = SeededRandom("\(film.id)-\(Showtime.dayKey.string(from: day))")
            var times = slots.filter { _ in rand.next() < 0.5 }
            if times.count < 3 { times = Array(slots.suffix(3)) }
            let list = times.compactMap { time -> Showtime? in
                if d == 0, isPast(time, on: day, now: now, cal: cal) { return nil }
                return Showtime(date: day, time: time, format: rand.next() < 0.6 ? "Legendado" : "Dublado", room: 1 + Int(rand.next() * 6))
            }
            return list.isEmpty ? nil : (day, list)
        }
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
