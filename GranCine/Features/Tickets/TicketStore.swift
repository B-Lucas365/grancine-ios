import Foundation
import Observation
import OSLog

@MainActor
@Observable
final class TicketStore {
    private(set) var tickets: [Ticket] = []
    private let url: URL

    init(fileName: String = "tickets.json") {
        url = URL.applicationSupportDirectory.appending(path: fileName)
        load()
    }

    var upcoming: [Ticket] { tickets.filter(\.isUpcoming).sorted { $0.sessionStart < $1.sessionStart } }
    var past: [Ticket] { tickets.filter { !$0.isUpcoming }.sorted { $0.sessionStart > $1.sessionStart } }

    func ticket(_ id: UUID) -> Ticket? { tickets.first { $0.id == id } }

    func add(_ ticket: Ticket) {
        tickets.insert(ticket, at: 0)
        save()
    }

    func remove(_ id: UUID) {
        tickets.removeAll { $0.id == id }
        save()
    }

    private static let logger = Logger(subsystem: "dev.grancine", category: "TicketStore")

    private func load() {
        guard FileManager.default.fileExists(atPath: url.path()) else { return }
        do {
            tickets = try JSONDecoder().decode([Ticket].self, from: Data(contentsOf: url))
        } catch {
            Self.logger.error("Falha ao ler ingressos: \(error.localizedDescription)")
        }
    }

    private func save() {
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(tickets).write(to: url, options: [.atomic, .completeFileProtection])
        } catch {
            Self.logger.error("Falha ao salvar ingressos: \(error.localizedDescription)")
        }
    }
}
