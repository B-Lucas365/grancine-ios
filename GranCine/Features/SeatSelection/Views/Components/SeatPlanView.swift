import SwiftUI

struct SeatPlanView: View {
    let model: SeatSelectionModel
    let map: SeatMap

    private let labelWidth: CGFloat = 16
    private let aisle: CGFloat = 22
    private let spacing: CGFloat = 4

    var body: some View {
        GeometryReader { proxy in
            let perRow = map.layout.seatsPerRow
            let available = proxy.size.width - 32 - labelWidth * 2 - aisle - spacing * CGFloat(perRow + 2)
            let size = min(30, floor(available / CGFloat(perRow)))
            ScrollView {
                VStack(spacing: 28) {
                    ScreenArc()
                    VStack(spacing: size * 0.32) {
                        ForEach(map.layout.rows, id: \.self) { row in
                            HStack(spacing: spacing) {
                                RowLabel(row: row).frame(width: labelWidth)
                                seats(row: row, numbers: 1...(perRow / 2), size: size)
                                Color.clear.frame(width: aisle - spacing, height: 1)
                                seats(row: row, numbers: (perRow / 2 + 1)...perRow, size: size)
                                RowLabel(row: row).frame(width: labelWidth)
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 20)
                .frame(maxWidth: .infinity)
            }
            .scrollIndicators(.hidden)
        }
        .background(Color(hex: 0x0B0C0E))
    }

    private func seats(row: String, numbers: ClosedRange<Int>, size: CGFloat) -> some View {
        ForEach(numbers, id: \.self) { number in
            let id = "\(row)\(number)"
            SeatGlyph(state: map.state(of: id), isFocused: model.focused == id, number: number, size: size) {
                model.choose(id)
            }
        }
    }
}

private struct SeatGlyph: View {
    let state: SeatMap.State
    let isFocused: Bool
    let number: Int
    let size: CGFloat
    let action: () -> Void

    private var color: Color { Color(uiColor: SeatInstances.palette[state]!) }

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .bottom) {
                UnevenRoundedRectangle(topLeadingRadius: size * 0.32, bottomLeadingRadius: size * 0.12, bottomTrailingRadius: size * 0.12, topTrailingRadius: size * 0.32, style: .continuous)
                    .fill(color)
                Capsule()
                    .fill(.black.opacity(0.22))
                    .frame(width: size * 0.7, height: size * 0.16)
                    .padding(.bottom, size * 0.12)
                if state == .occupied {
                    Image(systemName: "xmark")
                        .font(.system(size: size * 0.3, weight: .bold))
                        .foregroundStyle(.white.opacity(0.28))
                        .frame(maxHeight: .infinity)
                }
                if state == .selected {
                    Text("\(number)")
                        .font(.system(size: size * 0.42, weight: .bold).monospacedDigit())
                        .foregroundStyle(.black)
                        .frame(maxHeight: .infinity)
                }
            }
            .frame(width: size, height: size)
            .scaleEffect(isFocused ? 1.12 : 1)
            .shadow(color: state == .selected ? color.opacity(0.6) : .clear, radius: 6)
        }
        .buttonStyle(.plain)
        .animation(.snappy, value: state)
        .animation(.snappy, value: isFocused)
        .accessibilityLabel("Assento \(number)")
        .accessibilityValue(state == .occupied ? "Ocupado" : state == .selected ? "Selecionado" : "Livre")
    }
}

private struct RowLabel: View {
    let row: String

    var body: some View {
        Text(row)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(.tertiary)
    }
}

private struct ScreenArc: View {
    var body: some View {
        VStack(spacing: 8) {
            ArcShape()
                .stroke(LinearGradient(colors: [.white.opacity(0.2), .white.opacity(0.9), .white.opacity(0.2)], startPoint: .leading, endPoint: .trailing), style: StrokeStyle(lineWidth: 4, lineCap: .round))
                .frame(height: 22)
                .shadow(color: .white.opacity(0.5), radius: 10, y: 6)
            Text("TELA")
                .font(.caption2.weight(.semibold))
                .tracking(4)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 24)
    }
}

private struct ArcShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.maxY), control: CGPoint(x: rect.midX, y: rect.minY - rect.height * 0.6))
        return path
    }
}
