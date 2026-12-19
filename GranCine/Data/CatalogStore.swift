import Foundation
import Observation

@MainActor
@Observable
final class CatalogStore {
    enum State { case loading, loaded, failed }

    private(set) var nowPlaying: [Film] = []
    private(set) var upcoming: [Film] = []
    private(set) var state: State = .loading
    private var detailed: [String: Film] = [:]

    var all: [Film] {
        let ids = Set(nowPlaying.map(\.id))
        return nowPlaying + upcoming.filter { !ids.contains($0.id) }
    }

    func load() async {
        guard nowPlaying.isEmpty else { return }
        state = .loading
        do {
            async let now = TMDBClient.nowPlaying()
            async let soon = TMDBClient.upcoming()
            nowPlaying = try await now
            upcoming = (try? await soon) ?? []
            state = .loaded
            await enrich(Array(nowPlaying.prefix(5)))
        } catch {
            state = .failed
        }
    }

    func details(for film: Film) async -> Film {
        if let cached = detailed[film.id] { return cached }
        guard let full = try? await TMDBClient.details(film) else { return film }
        store(full)
        return full
    }

    private func enrich(_ films: [Film]) async {
        await withTaskGroup(of: Film?.self) { group in
            for film in films { group.addTask { try? await TMDBClient.details(film) } }
            for await film in group { if let film { store(film) } }
        }
    }

    private func store(_ film: Film) {
        detailed[film.id] = film
        if let i = nowPlaying.firstIndex(where: { $0.id == film.id }) { nowPlaying[i] = film }
        if let i = upcoming.firstIndex(where: { $0.id == film.id }) { upcoming[i] = film }
    }
}
