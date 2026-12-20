import SwiftUI

struct SnackRow: View {
    let snack: Snack
    let quantity: Int
    let onChange: (Int) -> Void

    var body: some View {
        HStack(spacing: 14) {
            IconTile(symbol: snack.symbol, tint: snack.category.tint)
            VStack(alignment: .leading, spacing: 3) {
                Text(snack.name).font(.body.weight(.semibold))
                Text(snack.detail)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
                Text(snack.price.brl)
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .padding(.top, 2)
            }
            Spacer(minLength: 8)
            QuantityStepper(label: snack.name, value: quantity, range: 0...10, onChange: onChange)
        }
        .padding(14)
    }
}
