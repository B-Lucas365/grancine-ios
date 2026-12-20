import SwiftUI

struct RoutedStack<Root: View>: View {
    @Bindable var router: Router
    @ViewBuilder let root: () -> Root

    var body: some View {
        NavigationStack(path: $router.path) {
            root().navigationDestination(for: Route.self, destination: destination)
        }
        .environment(router)
    }

    @ViewBuilder
    private func destination(for route: Route) -> some View {
        switch route {
        case .film(let film): FilmDetailView(film: film)
        case .seats(let film, let showtime): SeatSelectionView(film: film, showtime: showtime)
        case .concessions(let booking): ConcessionsView(booking: booking)
        case .checkout(let booking): CheckoutView(booking: booking)
        }
    }
}
