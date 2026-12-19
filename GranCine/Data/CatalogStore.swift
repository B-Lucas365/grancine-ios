import Foundation
import Observation

@MainActor
@Observable
final class CatalogStore {
    enum Source { case loading, live, offline }

    private(set) var films: [Film] = []
    private(set) var source: Source = .loading

    func load() async {
        guard films.isEmpty else { return }
        do {
            let live = try await TMDBClient.nowPlaying()
            guard !live.isEmpty else { throw URLError(.zeroByteResource) }
            films = live
            source = .live
        } catch {
            films = MockCatalog.films
            source = .offline
        }
    }
}
