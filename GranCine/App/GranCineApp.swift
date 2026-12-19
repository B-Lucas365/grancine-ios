import SwiftUI

@main
struct GranCineApp: App {
    @State private var catalog = CatalogStore()
    @State private var checkout = Checkout()

    init() {
        URLCache.shared = URLCache(memoryCapacity: 64 << 20, diskCapacity: 256 << 20)
    }

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(catalog)
                .environment(checkout)
                .preferredColorScheme(.dark)
                .tint(Theme.accent)
        }
    }
}

enum Route: Hashable {
    case film(Film)
    case seats(Film, Showtime)
}

struct RootView: View {
    @Environment(CatalogStore.self) private var catalog
    @State private var path: [Route] = []
    @Namespace private var zoom

    var body: some View {
        NavigationStack(path: $path) {
            HomeView(zoom: zoom)
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .film(let film):
                        FilmDetailView(film: film)
                            .navigationTransition(.zoom(sourceID: film.id, in: zoom))
                    case .seats(let film, let showtime):
                        SeatsView(film: film, showtime: showtime)
                    }
                }
        }
        .task {
            await catalog.load()
            #if DEBUG
            if let i = CommandLine.arguments.firstIndex(of: "-demo"), CommandLine.arguments.indices.contains(i + 1),
               let film = catalog.films.first,
               let show = Sessions.upcoming(for: film).sorted(by: { $0.key < $1.key }).first(where: { !$0.value.isEmpty })?.value.first {
                path = CommandLine.arguments[i + 1] == "seats" ? [.film(film), .seats(film, show)] : [.film(film)]
            }
            #endif
        }
    }
}
