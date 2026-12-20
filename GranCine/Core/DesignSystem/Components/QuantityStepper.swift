import SwiftUI

struct QuantityStepper: View {
    let label: String
    let value: Int
    let range: ClosedRange<Int>
    let onChange: (Int) -> Void

    var body: some View {
        HStack(spacing: 0) {
            if value > range.lowerBound {
                Button { onChange(value - 1) } label: {
                    Image(systemName: "minus").frame(width: 36, height: 36)
                }
                Text(value, format: .number)
                    .monospacedDigit()
                    .frame(minWidth: 16)
                    .contentTransition(.numericText(value: Double(value)))
            }
            Button { onChange(value + 1) } label: {
                Image(systemName: "plus").frame(width: 36, height: 36)
            }
            .disabled(value >= range.upperBound)
        }
        .font(.subheadline.weight(.semibold))
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .capsule)
        .animation(.snappy, value: value)
        .sensoryFeedback(.selection, trigger: value)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityValue("\(value)")
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: if value < range.upperBound { onChange(value + 1) }
            case .decrement: if value > range.lowerBound { onChange(value - 1) }
            @unknown default: break
            }
        }
    }
}
