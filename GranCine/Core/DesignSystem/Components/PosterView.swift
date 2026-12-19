import SwiftUI

struct PosterView: View {
    let film: Film
    var radius: CGFloat = 12

    var body: some View {
        Color.clear
            .aspectRatio(2 / 3, contentMode: .fit)
            .overlay { RemoteImage(url: film.posterURL) }
            .clipShape(.rect(cornerRadius: radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(Theme.hairline))
            .accessibilityLabel(film.title)
    }
}
