import SwiftUI

struct ConcessionsView: View {
    @Environment(Router.self) private var router
    let booking: Booking

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    ForEach(Snack.Category.allCases) { category in
                        CategorySection(category: category, booking: booking)
                            .id(category)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
            .safeAreaBar(edge: .top) {
                CategoryChips { category in
                    withAnimation(.smooth) { proxy.scrollTo(category, anchor: .top) }
                }
            }
        }
        .safeAreaBar(edge: .bottom) {
            ConcessionsBar(booking: booking) { router.push(.checkout(booking)) }
        }
        .navigationTitle("Bomboniere")
        .navigationSubtitle("\(booking.film.title) · \(booking.showtime.dayLabel), \(booking.showtime.time)")
        .toolbar(.hidden, for: .tabBar)
    }
}

private struct CategorySection: View {
    let category: Snack.Category
    let booking: Booking

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: category.symbol).foregroundStyle(category.tint)
                Text(category.rawValue)
            }
            .font(.title3.weight(.bold))
            VStack(spacing: 0) {
                let items = Snack.items(in: category)
                ForEach(items) { snack in
                    SnackRow(snack: snack, quantity: booking.quantity(of: snack)) {
                        booking.setQuantity($0, for: snack)
                    }
                    if snack != items.last {
                        Divider().padding(.leading, 80)
                    }
                }
            }
            .background(Theme.raised, in: .rect(cornerRadius: 24, style: .continuous))
        }
    }
}

private struct CategoryChips: View {
    let onSelect: (Snack.Category) -> Void

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(Snack.Category.allCases) { category in
                    Button { onSelect(category) } label: {
                        Label(category.rawValue, systemImage: category.symbol)
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 6)
                            .frame(height: 34)
                    }
                    .buttonStyle(.glass)
                }
            }
            .padding(.horizontal, 16)
        }
        .scrollIndicators(.hidden)
        .padding(.vertical, 6)
    }
}

private struct ConcessionsBar: View {
    let booking: Booking
    let onContinue: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(booking.total.brl)
                    .font(.title3.weight(.bold).monospacedDigit())
                    .contentTransition(.numericText())
                Text(summary)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button(action: onContinue) {
                Text(booking.snackCount == 0 ? "Pular" : "Continuar")
                    .font(.headline)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 48)
            }
            .buttonStyle(.glassProminent)
        }
        .padding(16)
        .glassEffect(.regular, in: .rect(cornerRadius: 28, style: .continuous))
        .padding(.horizontal, 12)
        .animation(.smooth, value: booking.total)
    }

    private var summary: String {
        let tickets = booking.seats.count == 1 ? "1 ingresso" : "\(booking.seats.count) ingressos"
        switch booking.snackCount {
        case 0: return tickets
        case 1: return "\(tickets) · 1 item"
        default: return "\(tickets) · \(booking.snackCount) itens"
        }
    }
}
