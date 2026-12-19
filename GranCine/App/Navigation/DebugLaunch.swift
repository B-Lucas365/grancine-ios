#if DEBUG
import Foundation

@MainActor
enum DebugLaunch {
    static func apply(to router: Router, catalog: CatalogStore) {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "-demo"), args.indices.contains(i + 1),
              let film = catalog.nowPlaying.first else { return }
        router.push(.film(film))
        if args[i + 1] == "seats", let showtime = ShowtimeSchedule.days(for: film).first?.showtimes.first {
            router.push(.seats(film, showtime))
        }
    }
}
#endif
