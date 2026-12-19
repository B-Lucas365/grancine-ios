import SwiftUI

struct PosterView: View {
    let film: Film

    var body: some View {
        Color.clear
            .aspectRatio(2 / 3, contentMode: .fit)
            .overlay {
                if let url = film.posterURL {
                    AsyncImage(url: url, transaction: Transaction(animation: .easeOut(duration: 0.3))) { phase in
                        if let image = phase.image {
                            image.resizable().scaledToFill()
                        } else {
                            GeneratedArt(film: film, showsTitle: false)
                        }
                    }
                } else {
                    GeneratedArt(film: film, showsTitle: true)
                }
            }
            .clipShape(.rect(cornerRadius: 14))
            .overlay(RoundedRectangle(cornerRadius: 14).strokeBorder(Theme.line))
    }
}

struct BackdropView: View {
    let film: Film

    var body: some View {
        if let url = film.backdropURL {
            AsyncImage(url: url, transaction: Transaction(animation: .easeOut(duration: 0.4))) { phase in
                if let image = phase.image {
                    image.resizable().scaledToFill()
                } else {
                    GeneratedArt(film: film, showsTitle: false)
                }
            }
        } else {
            GeneratedArt(film: film, showsTitle: false)
        }
    }
}

struct GeneratedArt: View {
    let film: Film
    let showsTitle: Bool

    var body: some View {
        let p = film.palette
        ZStack {
            LinearGradient(colors: [Color(hex: p[0]), Color(hex: p[1])], startPoint: .top, endPoint: .bottom)
            Circle()
                .fill(RadialGradient(colors: [Color(hex: p[2]), .clear], center: .center, startRadius: 0, endRadius: 120))
                .scaleEffect(1.4)
                .offset(y: -30)
                .blendMode(.screen)
            if showsTitle {
                VStack {
                    Spacer()
                    Text(film.title)
                        .font(.headline.weight(.bold))
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white)
                        .padding(12)
                }
            }
        }
    }
}
