import SwiftUI

struct MapPanel: View {
    @Environment(Router.self) private var router
    let model: SeatSelectionModel
    let map: SeatMap

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Grabber(isExpanded: model.isPanelExpanded) { model.setPanelExpanded(!model.isPanelExpanded) }
            if model.isPanelExpanded {
                details
                    .transition(.opacity.combined(with: .move(edge: .bottom)))
                Divider()
            }
            checkoutRow
        }
        .padding(.horizontal, 18)
        .padding(.bottom, 18)
        .padding(.top, 8)
        .glassEffect(.regular, in: .rect(cornerRadius: 30, style: .continuous))
        .padding(.horizontal, 10)
        .contentShape(.rect)
        .gesture(DragGesture(minimumDistance: 12).onEnded { value in
            if value.translation.height > 30 { model.setPanelExpanded(false) }
            if value.translation.height < -30 { model.setPanelExpanded(true) }
        })
        .animation(.smooth, value: map.selected)
        .animation(.smooth, value: model.focused)
        .animation(.spring(duration: 0.4, bounce: 0.15), value: model.isPanelExpanded)
    }

    @ViewBuilder
    private var details: some View {
        VStack(alignment: .leading, spacing: 14) {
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
        }
    }

    private var checkoutRow: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(model.isPanelExpanded || map.selected.isEmpty ? "Total: \(map.total.brl)" : map.selected.joined(separator: ", "))
                    .font(.headline.monospacedDigit())
                    .lineLimit(1)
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
}

private struct Grabber: View {
    let isExpanded: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 5) {
                Capsule().fill(.white.opacity(0.25)).frame(width: 36, height: 5)
                Image(systemName: isExpanded ? "chevron.compact.down" : "chevron.compact.up")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, minHeight: 30)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isExpanded ? "Recolher detalhes" : "Mostrar detalhes")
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
