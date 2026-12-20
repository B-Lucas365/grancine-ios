import Foundation

struct Showtime: Identifiable, Hashable, Sendable {
    enum Format: String, Sendable, CaseIterable {
        case subtitled = "Legendado"
        case dubbed = "Dublado"

        var symbol: String { self == .subtitled ? "captions.bubble" : "waveform" }
    }

    let date: Date
    let time: String
    let format: Format
    let room: Int

    var id: String { "\(Self.dayKey.string(from: date))-\(time)" }

    func sessionID(for film: Film) -> String { "\(film.id)-\(id)" }

    var start: Date {
        let parts = time.split(separator: ":").compactMap { Int($0) }
        guard parts.count == 2 else { return date }
        return Calendar.current.date(bySettingHour: parts[0], minute: parts[1], second: 0, of: date) ?? date
    }

    var dayLabel: String {
        let calendar = Calendar.current
        if calendar.isDateInToday(date) { return "Hoje" }
        if calendar.isDateInTomorrow(date) { return "Amanhã" }
        return date.formatted(.dateTime.weekday(.wide).day().month(.abbreviated).locale(.ptBR)).capitalized
    }

    static let dayKey: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()
}
