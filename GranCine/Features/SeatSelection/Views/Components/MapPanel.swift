import SwiftUI

struct MapPanel: View {
    @Environment(Router.self) private var router
    let model: SeatSelectionModel
    let map: SeatMap

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Capsule().fill(.white.opacity(0.25)).frame(width: 36, height: 5).frame(maxWidth: .infinity)
            if let seat = model.focusedSeat, let insight = model.insight(for: seat) {
                HStack(alignment: .firstTextBaseline) {
                    Text("Fileira \(seat.row), Assento \(seat.number)").font(.title3.weight(.bold))
                    Spacer()
                    InsightBadge(text: insight.summary, color: .teal)
                }
            } else {
                Label("Toque em uma poltrona livre para escolher", systemImage: "hand.tap")
                    .font(.subheadline.weight(.medium))
            }
            SeatLegend()
            if let seat = model.focusedSeat {
                Button {
                    model.showSeatView(seat.id)
                } label: {
                    Label("Ver visão do assento", systemImage: "video")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 46)
                }
                .buttonStyle(.glass)
            }
            if !map.selected.isEmpty {
                SelectedSeatsRow(ids: map.selected, onRemove: model.remove)
            }
            Divider()
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Total: \(map.total.brl)")
                        .font(.headline.monospacedDigit())
                        .contentTransition(.numericText())
                    Text(map.selected.count == 1 ? "1 ingresso" : "\(map.selected.count) ingressos")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button {
                    if let booking = model.makeBooking() { router.push(.concessions(booking)) }
                } label: {
                    Text(map.selected.isEmpty ? "Comprar" : "Comprar \(map.total.brl)")
                        .font(.headline)
                        .padding(.horizontal, 10)
                        .frame(minHeight: 46)
                }
                .buttonStyle(.glassProminent)
                .disabled(map.selected.isEmpty)
            }
        }
        .padding(18)
        .glassEffect(.regular, in: .rect(cornerRadius: 30, style: .continuous))
        .padding(.horizontal, 10)
        .animation(.smooth, value: map.selected)
        .animation(.smooth, value: model.focused)
    }
}

private struct SelectedSeatsRow: View {
    let ids: [String]
    let onRemove: (String) -> Void

    var body: some View {
        ScrollView(.horizontal) {
            HStack(spacing: 8) {
                ForEach(ids, id: \.self) { id in
                    Button { onRemove(id) } label: {
                        HStack(spacing: 4) {
                            Text(id).font(.subheadline.weight(.semibold).monospacedDigit())
                            Image(systemName: "xmark").font(.caption2.weight(.bold)).foregroundStyle(.secondary)
                        }
                        .padding(.horizontal, 12)
                        .frame(height: 30)
                        .background(Theme.accent.opacity(0.16), in: .capsule)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Remover assento \(id)")
                }
            }
        }
        .scrollIndicators(.hidden)
    }
}
