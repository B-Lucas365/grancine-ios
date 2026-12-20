import SwiftUI

struct AppTabView: View {
    @Environment(CatalogStore.self) private var catalog
    @Environment(AppNavigation.self) private var navigation
    @State private var filmsRouter = Router()
    @State private var searchRouter = Router()

    var body: some View {
        @Bindable var navigation = navigation
        TabView(selection: $navigation.section) {
            Tab("Filmes", systemImage: "film.stack", value: .films) {
                RoutedStack(router: filmsRouter) { HomeView() }
            }
            Tab("Ingressos", systemImage: "ticket", value: .tickets) {
                NavigationStack(path: $navigation.ticketsPath) { TicketsView() }
            }
            Tab("Buscar", systemImage: "magnifyingglass", value: .search, role: .search) {
                RoutedStack(router: searchRouter) { SearchView() }
            }
        }
        .tabBarMinimizeBehavior(.onScrollDown)
        .task {
            await catalog.load()
            #if DEBUG
            DebugLaunch.apply(to: filmsRouter, catalog: catalog, navigation: navigation)
            #endif
        }
    }
}
