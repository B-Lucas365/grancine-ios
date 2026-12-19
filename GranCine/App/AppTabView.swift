import SwiftUI

struct AppTabView: View {
    enum Section: Hashable { case films, tickets, search }

    @Environment(CatalogStore.self) private var catalog
    @State private var section: Section = .films
    @State private var filmsRouter = Router()
    @State private var searchRouter = Router()

    var body: some View {
        TabView(selection: $section) {
            Tab("Filmes", systemImage: "film.stack", value: .films) {
                RoutedStack(router: filmsRouter) { HomeView() }
            }
            Tab("Ingressos", systemImage: "ticket", value: .tickets) {
                NavigationStack { TicketsView() }
            }
            Tab("Buscar", systemImage: "magnifyingglass", value: .search, role: .search) {
                RoutedStack(router: searchRouter) { SearchView() }
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .task {
            await catalog.load()
            #if DEBUG
            DebugLaunch.apply(to: filmsRouter, catalog: catalog)
            #endif
        }
    }
}
