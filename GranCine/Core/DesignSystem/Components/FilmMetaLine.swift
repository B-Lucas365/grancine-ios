import SwiftUI

struct FilmMetaLine: View {
    let film: Film

    var body: some View {
        HStack(spacing: 6) {
            if let certification = film.certification { RatingBadge(rating: certification) }
            Text(film.meta)
        }
        .font(.footnote.weight(.medium))
        .foregroundStyle(.white.opacity(0.75))
    }
}
