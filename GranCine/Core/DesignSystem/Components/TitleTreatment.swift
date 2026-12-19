import SwiftUI

struct TitleTreatment: View {
    let film: Film
    var height: CGFloat = 84

    var body: some View {
        if let logo = film.logoURL {
            AsyncImage(url: logo) { phase in
                if let image = phase.image {
                    image.resizable().scaledToFit().shadow(color: .black.opacity(0.5), radius: 12)
                } else {
                    title.opacity(0)
                }
            }
            .frame(maxWidth: 280, maxHeight: height)
            .accessibilityLabel(film.title)
        } else {
            title
        }
    }

    private var title: some View {
        Text(film.title)
            .font(.largeTitle.weight(.bold))
            .fontWidth(.condensed)
            .multilineTextAlignment(.center)
            .lineLimit(2)
            .minimumScaleFactor(0.7)
    }
}
