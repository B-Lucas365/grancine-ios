import SwiftUI

@main
struct GranCineApp: App {
    @State private var catalog = CatalogStore(repository: TMDBMovieRepository())

    init() {
        URLCache.shared = URLCache(memoryCapacity: 64 << 20, diskCapacity: 256 << 20)
    }

    var body: some Scene {
        WindowGroup {
            AppTabView()
                .environment(catalog)
                .preferredColorScheme(.dark)
                .tint(Theme.accent)
        }
    }
}
