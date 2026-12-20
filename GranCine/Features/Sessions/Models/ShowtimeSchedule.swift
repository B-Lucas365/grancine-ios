import Foundation

struct ShowtimeSchedule {
    struct Day: Identifiable {
        let date: Date
        let showtimes: [Showtime]
        var id: Date { date }
    }

    private static let slots = ["13:10", "14:20", "15:45", "17:00", "18:30", "19:40", "21:00", "22:10"]

    static func days(for film: Film, count: Int = 6, now: Date = .now, calendar: Calendar = .current) -> [Day] {
        let today = calendar.startOfDay(for: now)
        return (0..<count).compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: offset, to: today) else { return nil }
            var random = SeededRandom("\(film.id)-\(Showtime.dayKey.string(from: day))")
            var times = slots.filter { _ in random.next() < 0.5 }
            if times.count < 3 { times = Array(slots.suffix(3)) }
            let showtimes = times.compactMap { time -> Showtime? in
                guard let start = date(time, on: day, calendar: calendar), start > now else { return nil }
                return Showtime(
                    date: day,
                    time: time,
                    format: random.next() < 0.6 ? .subtitled : .dubbed,
                    room: 1 + Int(random.next() * 6)
                )
            }
            return showtimes.isEmpty ? nil : Day(date: day, showtimes: showtimes)
        }
    }

    private static func date(_ time: String, on day: Date, calendar: Calendar) -> Date? {
        let parts = time.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2 else { return nil }
        return calendar.date(bySettingHour: parts[0], minute: parts[1], second: 0, of: day)
    }
}
