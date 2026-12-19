import SwiftUI

struct OverviewSection: View {
    let film: Film
    @State private var expanded = false

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let tagline = film.tagline {
                Text(tagline).font(.headline)
            }
            Text(film.overview.isEmpty ? "Sinopse indisponível." : film.overview)
                .font(.callout)
                .foregroundStyle(.secondary)
                .lineLimit(expanded ? nil : 4)
            if film.overview.count > 220 {
                Button(expanded ? "menos" : "mais") {
                    withAnimation(.smooth) { expanded.toggle() }
                }
                .font(.callout.weight(.semibold))
            }
        }
        .padding(.horizontal, 20)
    }
}
