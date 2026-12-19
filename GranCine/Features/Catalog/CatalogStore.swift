import Foundation
import Observation

@MainActor
@Observable
final class CatalogStore {
    enum State: Equatable { case idle, loading, loaded, failed }

    private(set) var nowPlaying: [Film] = []
    private(set) var upcoming: [Film] = []
    private(set) var state: State = .idle

    @ObservationIgnored private let repository: MovieRepository
    @ObservationIgnored private var detailed: [String: Film] = [:]

    static let featuredCount = 5

    init(repository: MovieRepository) {
        self.repository = repository
    }

    var featured: [Film] { Array(nowPlaying.prefix(Self.featuredCount)) }
    var inTheaters: [Film] { Array(nowPlaying.dropFirst(Self.featuredCount)) }

    var all: [Film] {
        let ids = Set(nowPlaying.map(\.id))
        return nowPlaying + upcoming.filter { !ids.contains($0.id) }
    }

    func load() async {
        guard state != .loading, nowPlaying.isEmpty else { return }
        state = .loading
        do {
            async let now = repository.nowPlaying()
            async let soon = repository.upcoming()
            nowPlaying = try await now
            upcoming = (try? await soon) ?? []
            state = .loaded
            await prefetchDetails(for: featured)
        } catch {
            state = .failed
        }
    }

    func details(for film: Film) async -> Film {
        if let cached = detailed[film.id] { return cached }
        guard let full = try? await repository.details(for: film) else { return film }
        store(full)
        return full
    }

    private func prefetchDetails(for films: [Film]) async {
        let repository = repository
        await withTaskGroup(of: Film?.self) { group in
            for film in films {
                group.addTask { try? await repository.details(for: film) }
            }
            for await film in group {
                if let film { store(film) }
            }
        }
    }

    private func store(_ film: Film) {
        detailed[film.id] = film
        if let i = nowPlaying.firstIndex(where: { $0.id == film.id }) { nowPlaying[i] = film }
        if let i = upcoming.firstIndex(where: { $0.id == film.id }) { upcoming[i] = film }
    }
}
