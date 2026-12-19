import SwiftUI

struct HomeView: View {
    let zoom: Namespace.ID
    @Environment(CatalogStore.self) private var catalog

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                if let hero = catalog.films.first {
                    HeroCard(film: hero, zoom: zoom)
                }
                if catalog.films.count > 1 {
                    section("Em cartaz") {
                        ScrollView(.horizontal) {
                            LazyHStack(spacing: 14) {
                                ForEach(catalog.films.dropFirst()) { film in
                                    NavigationLink(value: Route.film(film)) {
                                        PosterCard(film: film)
                                            .matchedTransitionSource(id: film.id, in: zoom)
                                    }
                                    .buttonStyle(.plain)
                                    .scrollTransition(.interactive, axis: .horizontal) { content, phase in
                                        content
                                            .rotation3DEffect(.degrees(phase.value * -18), axis: (x: 0, y: 1, z: 0), perspective: 0.6)
                                            .scaleEffect(1 - abs(phase.value) * 0.06)
                                            .opacity(1 - abs(phase.value) * 0.25)
                                    }
                                }
                            }
                            .scrollTargetLayout()
                            .padding(.horizontal, 20)
                        }
                        .scrollTargetBehavior(.viewAligned)
                        .scrollIndicators(.hidden)
                    }
                }
                if catalog.source == .offline {
                    Label("Catálogo de demonstração (sem conexão com o TMDB)", systemImage: "wifi.slash")
                        .font(.footnote)
                        .foregroundStyle(Theme.muted)
                        .padding(.horizontal, 20)
                }
            }
            .padding(.bottom, 40)
        }
        .background(Theme.ink)
        .overlay {
            if catalog.source == .loading { ProgressView().controlSize(.large) }
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                Text("GranCine")
                    .font(.title3.weight(.heavy))
                    .foregroundStyle(Theme.accent)
            }
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private func section(_ title: String, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.title2.weight(.bold))
                .padding(.horizontal, 20)
            content()
        }
    }
}

private struct HeroCard: View {
    let film: Film
    let zoom: Namespace.ID

    var body: some View {
        NavigationLink(value: Route.film(film)) {
            ZStack(alignment: .bottomLeading) {
                BackdropView(film: film)
                    .frame(height: 460)
                    .clipped()
                    .visualEffect { content, proxy in
                        let y = proxy.frame(in: .scrollView).minY
                        return content.offset(y: y > 0 ? -y * 0.5 : -y * 0.35)
                    }
                LinearGradient(colors: [.clear, .black.opacity(0.4), .black], startPoint: .top, endPoint: .bottom)
                VStack(alignment: .leading, spacing: 10) {
                    Text("EM DESTAQUE")
                        .font(.caption.weight(.bold))
                        .tracking(1.5)
                        .foregroundStyle(Theme.accent)
                    Text(film.title)
                        .font(.largeTitle.weight(.heavy))
                        .foregroundStyle(.white)
                        .lineLimit(2)
                    Text(film.meta)
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.7))
                    Label("Comprar ingresso", systemImage: "ticket.fill")
                        .font(.headline)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 12)
                        .foregroundStyle(.black)
                        .background(Theme.accent, in: .capsule)
                        .padding(.top, 6)
                }
                .padding(20)
            }
            .frame(height: 460)
            .clipped()
            .matchedTransitionSource(id: film.id, in: zoom)
        }
        .buttonStyle(.plain)
    }
}

private struct PosterCard: View {
    let film: Film

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            PosterView(film: film)
                .frame(width: 150)
                .shadow(color: .black.opacity(0.5), radius: 12, y: 8)
            Text(film.title)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
            Text(film.genres.first ?? " ")
                .font(.caption)
                .foregroundStyle(Theme.muted)
        }
        .frame(width: 150)
        .contentShape(.rect)
    }
}
