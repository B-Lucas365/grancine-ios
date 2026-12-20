import SwiftUI

struct SeatViewHeader: View {
    let seat: TheaterLayout.Seat
    let isIdeal: Bool
    let onBack: () -> Void

    var body: some View {
        HStack {
            Button(action: onBack) {
                Label("Voltar ao mapa", systemImage: "chevron.left")
                    .font(.subheadline.weight(.semibold))
                    .frame(minHeight: 36)
            }
            .buttonStyle(.glass)
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text("Fileira \(seat.row) · Assento \(seat.number)").font(.subheadline.weight(.bold))
                if isIdeal { InsightBadge(text: "Vista ideal", symbol: "star.circle.fill") }
            }
        }
        .padding(12)
        .glassEffect(.regular, in: .rect(cornerRadius: 24, style: .continuous))
        .padding(.horizontal, 10)
    }
}

struct SeatViewPanel: View {
    let model: SeatSelectionModel
    let seat: TheaterLayout.Seat
    let state: SeatMap.State

    var body: some View {
        let insight = model.insight(for: seat)
        VStack(alignment: .leading, spacing: 14) {
            Capsule().fill(.white.opacity(0.25)).frame(width: 36, height: 5).frame(maxWidth: .infinity)
            HStack {
                SeatStepper(seat: seat, model: model)
                Spacer()
                Button {
                    model.toggleHouseLights()
                } label: {
                    Image(systemName: model.houseLightsOn ? "sun.max.fill" : "moon.stars.fill")
                        .contentTransition(.symbolEffect(.replace))
                        .frame(width: 40, height: 40)
                }
                .buttonStyle(.glass)
                .accessibilityLabel(model.houseLightsOn ? "Apagar as luzes da sala" : "Acender as luzes da sala")
            }
            VStack(alignment: .leading, spacing: 3) {
                Text("Fileira \(seat.row), Assento \(seat.number) · \(insight?.summary ?? "")")
                    .font(.headline)
                Text(state == .occupied ? "Assento ocupado nesta sessão" : insight?.detail ?? "")
                    .font(.subheadline)
                    .foregroundStyle(state == .occupied ? .red : .secondary)
            }
            Button {
                model.confirmSeatView()
            } label: {
                Label(confirmTitle(price: insight?.category.price), systemImage: "checkmark.seal.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(.glassProminent)
            .disabled(state == .occupied)
        }
        .padding(18)
        .glassEffect(.regular, in: .rect(cornerRadius: 30, style: .continuous))
        .padding(.horizontal, 10)
        .animation(.smooth, value: seat.id)
    }

    private func confirmTitle(price: Decimal?) -> String {
        if state == .selected { return "Assento escolhido" }
        return "Confirmar assento · \((price ?? 0).brl)"
    }
}

private struct SeatStepper: View {
    let seat: TheaterLayout.Seat
    let model: SeatSelectionModel

    var body: some View {
        HStack(spacing: 0) {
            Button { model.step(-1) } label: {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.left")
                    if model.canStep(-1) { Text("Assento \(seat.number - 1)") }
                }
                .frame(minHeight: 40)
                .padding(.horizontal, 10)
            }
            .disabled(!model.canStep(-1))
            Divider().frame(height: 22)
            Button { model.step(1) } label: {
                HStack(spacing: 6) {
                    if model.canStep(1) { Text("Assento \(seat.number + 1)") }
                    Image(systemName: "chevron.right")
                }
                .frame(minHeight: 40)
                .padding(.horizontal, 10)
            }
            .disabled(!model.canStep(1))
        }
        .font(.subheadline.weight(.medium))
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .capsule)
    }
}
