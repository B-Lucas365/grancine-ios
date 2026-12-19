import SwiftUI

struct InformationSection: View {
    let film: Film

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Informações")
                .font(.title3.weight(.bold))
                .accessibilityAddTraits(.isHeader)
            Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 12) {
                ForEach(rows, id: \.label) { row in
                    GridRow {
                        Label(row.label, systemImage: row.symbol).foregroundStyle(.secondary)
                        Text(row.value)
                    }
                    .font(.subheadline)
                }
            }
        }
        .padding(.horizontal, 20)
    }

    private var rows: [(label: String, value: String, symbol: String)] {
        var rows: [(String, String, String)] = []
        if let director = film.director { rows.append(("Direção", director, "megaphone")) }
        if let date = film.releaseDate {
            rows.append(("Estreia", date.formatted(.dateTime.day().month(.wide).year().locale(.ptBR)), "calendar"))
        }
        if let duration = film.duration { rows.append(("Duração", duration, "clock")) }
        if !film.genres.isEmpty { rows.append(("Gêneros", film.genres.joined(separator: ", "), "theatermasks")) }
        if let score = film.score, score > 0 { rows.append(("Nota TMDB", String(format: "%.1f de 10", score), "star")) }
        return rows
    }
}
