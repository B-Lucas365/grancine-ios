#if DEBUG
import Foundation

@MainActor
enum DebugLaunch {
    static func apply(to router: Router, catalog: CatalogStore, navigation: AppNavigation) {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "-demo"), args.indices.contains(i + 1) else { return }
        let target = args[i + 1]
        if target == "tickets" {
            navigation.section = .tickets
            return
        }
        guard let film = catalog.nowPlaying.first else { return }
        router.push(.film(film))
        guard let showtime = ShowtimeSchedule.days(for: film).first?.showtimes.first else { return }
        switch target {
        case "seats":
            router.push(.seats(film, showtime))
        case "snacks", "checkout":
            let booking = Booking(film: film, showtime: showtime, seats: [
                Booking.Seat(id: "F6", category: .vip),
                Booking.Seat(id: "F7", category: .vip),
            ])
            booking.setQuantity(1, for: Snack.menu[1])
            booking.setQuantity(2, for: Snack.menu[5])
            router.push(.concessions(booking))
            if target == "checkout" { router.push(.checkout(booking)) }
        default:
            break
        }
    }
}
#endif
