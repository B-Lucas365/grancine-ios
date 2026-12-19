import SwiftUI

struct DetailHeader: View {
    let film: Film
    var height: CGFloat = 560

    @Environment(\.openURL) private var openURL

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.clear
                .frame(height: height)
                .overlay { RemoteImage(url: film.backdropURL) }
                .clipped()
                .visualEffect { content, proxy in
                    let pull = max(0, proxy.frame(in: .scrollView).minY)
                    return content
                        .scaleEffect(1 + pull / height, anchor: .bottom)
                        .offset(y: -pull)
                }
            LinearGradient(stops: [
                .init(color: .clear, location: 0.35),
                .init(color: .black.opacity(0.8), location: 0.75),
                .init(color: .black, location: 1),
            ], startPoint: .top, endPoint: .bottom)
            VStack(spacing: 14) {
                TitleTreatment(film: film, height: 96)
                FilmMetaLine(film: film)
                actions
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
        }
    }

    private var actions: some View {
        VStack(spacing: 10) {
            Button {} label: {
                Label("Comprar ingressos", systemImage: "ticket.fill")
                    .font(.headline)
                    .frame(maxWidth: .infinity, minHeight: 50)
            }
            .buttonStyle(.glassProminent)
            .disabled(true)
            .accessibilityHint("Venda de ingressos em breve")

            if let trailer = film.trailerURL {
                Button {
                    openURL(trailer)
                } label: {
                    Label("Trailer", systemImage: "play.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 50)
                }
                .buttonStyle(.glass)
            }
        }
        .padding(.top, 6)
    }
}
