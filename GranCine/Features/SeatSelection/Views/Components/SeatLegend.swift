import SwiftUI

struct SeatLegend: View {
    var body: some View {
        HStack(spacing: 14) {
            item("Livre", .available)
            item("Ocupado", .occupied)
            item("Selecionado", .selected)
        }
        .font(.caption)
        .foregroundStyle(.secondary)
    }

    private func item(_ title: String, _ state: SeatMap.State) -> some View {
        HStack(spacing: 5) {
            Circle().fill(Color(uiColor: SeatInstances.palette[state]!)).frame(width: 8, height: 8)
            Text(title)
        }
    }
}

struct InsightBadge: View {
    let text: String
    var symbol: String?
    var color: Color = .green

    var body: some View {
        HStack(spacing: 4) {
            if let symbol { Image(systemName: symbol) }
            Text(text)
        }
        .font(.caption.weight(.semibold))
        .foregroundStyle(color)
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(color.opacity(0.14), in: .capsule)
        .overlay(Capsule().strokeBorder(color.opacity(0.35)))
    }
}
