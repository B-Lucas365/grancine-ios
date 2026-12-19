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

@MainActor
@Observable
final class Router {
    var path: [Route] = []
}

struct RootView: View {
    @Environment(CatalogStore.self) private var catalog
    @State private var tab = "films"
    @State private var filmsRouter = Router()
    @State private var searchRouter = Router()

    var body: some View {
        TabView(selection: $tab) {
            Tab("Filmes", systemImage: "film.stack", value: "films") {
                RoutedStack(router: filmsRouter) { HomeView() }
            }
            Tab("Ingressos", systemImage: "ticket", value: "tickets") {
                NavigationStack { TicketsView() }
            }
            Tab("Buscar", systemImage: "magnifyingglass", value: "search", role: .search) {
                RoutedStack(router: searchRouter) { SearchView() }
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .task {
            await catalog.load()
            #if DEBUG
            openDemoRoute()
            #endif
        }
    }

    #if DEBUG
    private func openDemoRoute() {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "-demo"), args.indices.contains(i + 1), let film = catalog.nowPlaying.first else { return }
        switch args[i + 1] {
        case "film": filmsRouter.path = [.film(film)]
        case "seats":
            if let show = Sessions.upcoming(for: film).first?.showtimes.first {
                filmsRouter.path = [.film(film), .seats(film, show)]
            }
        default: break
        }
    }
    #endif
}

struct RoutedStack<Root: View>: View {
    @Bindable var router: Router
    @ViewBuilder let root: () -> Root

    var body: some View {
        NavigationStack(path: $router.path) {
            root()
                .navigationDestination(for: Route.self) { route in
                    switch route {
                    case .film(let film): FilmDetailView(film: film)
                    case .seats(let film, let showtime): SeatsView(film: film, showtime: showtime)
                    }
                }
        }
        .environment(router)
    }
}
