import SwiftUI

struct UpcomingCard: View {
    let film: Film

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            RemoteImage(url: film.backdropURL)
                .frame(width: 280, height: 158)
                .clipShape(.rect(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(Theme.hairline))
            VStack(alignment: .leading, spacing: 2) {
                Text(film.title).font(.subheadline.weight(.semibold)).lineLimit(1)
                if let date = film.releaseDate {
                    Text("Estreia \(date.formatted(.dateTime.day().month(.wide).locale(.ptBR)))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .frame(width: 280)
    }
}
