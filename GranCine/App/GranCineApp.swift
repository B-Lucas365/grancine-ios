import SwiftUI

@main
struct GranCineApp: App {
    @State private var catalog = CatalogStore(repository: TMDBMovieRepository())
    @State private var tickets = TicketStore()
    @State private var navigation = AppNavigation()

    init() {
        URLCache.shared = URLCache(memoryCapacity: 64 << 20, diskCapacity: 256 << 20)
    }

    var body: some Scene {
        WindowGroup {
            AppTabView()
                .environment(catalog)
                .environment(tickets)
                .environment(navigation)
                .preferredColorScheme(.dark)
                .tint(Theme.accent)
        }
    }
}
