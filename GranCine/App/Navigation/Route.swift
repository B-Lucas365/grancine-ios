enum Route: Hashable {
    case film(Film)
    case seats(Film, Showtime)
    case concessions(Booking)
    case checkout(Booking)
}
