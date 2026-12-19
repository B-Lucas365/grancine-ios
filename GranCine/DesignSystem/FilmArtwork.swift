import SwiftUI

struct RemoteImage: View {
    let url: URL?
    var contentMode: ContentMode = .fill

    var body: some View {
        AsyncImage(url: url, transaction: Transaction(animation: .easeOut(duration: 0.35))) { phase in
            if let image = phase.image {
                image.resizable().aspectRatio(contentMode: contentMode)
            } else {
                Rectangle().fill(Theme.raised.gradient)
            }
        }
    }
}

struct PosterView: View {
    let film: Film
    var radius: CGFloat = 12

    var body: some View {
        Color.clear
            .aspectRatio(2 / 3, contentMode: .fit)
            .overlay { RemoteImage(url: film.posterURL) }
            .clipShape(.rect(cornerRadius: radius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: radius, style: .continuous).strokeBorder(.white.opacity(0.08)))
            .accessibilityLabel(film.title)
    }
}

struct TitleTreatment: View {
    let film: Film
    var height: CGFloat = 84
    var alignment: Alignment = .center

    var body: some View {
        if let logo = film.logoURL {
            AsyncImage(url: logo) { phase in
                if let image = phase.image {
                    image.resizable().scaledToFit().shadow(color: .black.opacity(0.5), radius: 12)
                } else {
                    title.opacity(0)
                }
            }
            .frame(maxWidth: 280, maxHeight: height, alignment: alignment)
            .accessibilityLabel(film.title)
        } else {
            title
        }
    }

    private var title: some View {
        Text(film.title)
            .font(.largeTitle.weight(.bold))
            .fontWidth(.condensed)
            .multilineTextAlignment(alignment == .leading ? .leading : .center)
            .lineLimit(2)
            .minimumScaleFactor(0.7)
    }
}

struct RatingBadge: View {
    let rating: String

    var body: some View {
        Text(rating)
            .font(.caption2.weight(.heavy))
            .foregroundStyle(rating == "12" ? .black : .white)
            .frame(minWidth: 18, minHeight: 18)
            .padding(.horizontal, 2)
            .background(color, in: .rect(cornerRadius: 4, style: .continuous))
            .accessibilityLabel(rating == "L" ? "Livre para todos os públicos" : "Não recomendado para menores de \(rating) anos")
    }

    private var color: Color {
        switch rating {
        case "L": Color(hex: 0x0C9447)
        case "10": Color(hex: 0x0F7DC2)
        case "12": Color(hex: 0xF8C411)
        case "14": Color(hex: 0xE67824)
        case "16": Color(hex: 0xDB2827)
        default: Color(hex: 0x1D1815)
        }
    }
}
