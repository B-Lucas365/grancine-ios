#if DEBUG
import Foundation

@MainActor
enum DebugLaunch {
    static func apply(to router: Router, catalog: CatalogStore) {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "-demo"), args.indices.contains(i + 1),
              args[i + 1] == "film", let film = catalog.nowPlaying.first else { return }
        router.push(.film(film))
    }
}
#endif
