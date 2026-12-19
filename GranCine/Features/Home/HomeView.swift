import SwiftUI

struct HomeView: View {
    @Environment(CatalogStore.self) private var catalog

    var body: some View {
        Group {
            switch catalog.state {
            case .loading where catalog.nowPlaying.isEmpty:
                ProgressView().controlSize(.large)
            case .failed:
                ContentUnavailableView {
                    Label("Sem conexão", systemImage: "wifi.slash")
                } description: {
                    Text("Não foi possível carregar os filmes em cartaz.")
                } actions: {
                    Button("Tentar de novo") { Task { await catalog.load() } }
                        .buttonStyle(.glassProminent)
                }
            default:
                content
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.black)
        .toolbar(.hidden, for: .navigationBar)
    }

    private var content: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 36) {
                HeroCarousel(films: Array(catalog.nowPlaying.prefix(5)))
                Shelf(title: "Em cartaz", subtitle: "Sessões a partir de hoje") {
                    ForEach(catalog.nowPlaying.dropFirst(5)) { film in
                        NavigationLink(value: Route.film(film)) {
                            PosterView(film: film).frame(width: 132)
                        }
                        .buttonStyle(.plain)
                    }
                }
                if !catalog.upcoming.isEmpty {
                    Shelf(title: "Em breve", subtitle: "Estreias das próximas semanas") {
                        ForEach(catalog.upcoming) { film in
                            NavigationLink(value: Route.film(film)) {
                                UpcomingCard(film: film)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
            .padding(.bottom, 32)
        }
        .ignoresSafeArea(edges: .top)
        .scrollIndicators(.hidden)
    }
}

private struct HeroCarousel: View {
    let films: [Film]
    @State private var page: String?

    var body: some View {
        ScrollView(.horizontal) {
            LazyHStack(spacing: 0) {
                ForEach(films) { film in
                    HeroPage(film: film)
                        .containerRelativeFrame(.horizontal)
                        .id(film.id)
                }
            }
            .scrollTargetLayout()
        }
        .scrollTargetBehavior(.paging)
        .scrollPosition(id: $page)
        .scrollIndicators(.hidden)
        .frame(height: 600)
        .overlay(alignment: .bottom) { indicator.padding(.bottom, 10) }
        .visualEffect { content, proxy in
            let y = proxy.frame(in: .scrollView(axis: .vertical)).minY
            return content.offset(y: y > 0 ? -y : 0).scaleEffect(y > 0 ? 1 + y / 600 : 1, anchor: .bottom)
        }
        .task(id: page) {
            try? await Task.sleep(for: .seconds(7))
            guard !films.isEmpty else { return }
            let i = films.firstIndex { $0.id == page } ?? 0
            withAnimation(.smooth(duration: 0.8)) { page = films[(i + 1) % films.count].id }
        }
    }

    private var indicator: some View {
        HStack(spacing: 6) {
            ForEach(films) { film in
                Capsule()
                    .fill(.white.opacity(film.id == (page ?? films.first?.id) ? 0.95 : 0.35))
                    .frame(width: film.id == (page ?? films.first?.id) ? 18 : 6, height: 6)
            }
        }
        .animation(.smooth, value: page)
    }
}

private struct HeroPage: View {
    let film: Film

    var body: some View {
        NavigationLink(value: Route.film(film)) {
            ZStack(alignment: .bottom) {
                RemoteImage(url: film.backdropURL)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .clipped()
                LinearGradient(stops: [
                    .init(color: .black.opacity(0.35), location: 0),
                    .init(color: .clear, location: 0.25),
                    .init(color: .clear, location: 0.45),
                    .init(color: .black.opacity(0.85), location: 0.8),
                    .init(color: .black, location: 1),
                ], startPoint: .top, endPoint: .bottom)
                VStack(spacing: 14) {
                    TitleTreatment(film: film)
                    HStack(spacing: 6) {
                        if let c = film.certification { RatingBadge(rating: c) }
                        Text(film.meta)
                    }
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(.white.opacity(0.75))
                    Label("Ingressos", systemImage: "ticket.fill")
                        .font(.headline)
                        .padding(.horizontal, 26)
                        .frame(height: 48)
                        .glassEffect(.regular.tint(Theme.accent.opacity(0.85)).interactive(), in: .capsule)
                        .foregroundStyle(.black)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 44)
            }
        }
        .buttonStyle(.plain)
    }
}

private struct Shelf<Content: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder let content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.title2.weight(.bold))
                Text(subtitle).font(.subheadline).foregroundStyle(.secondary)
            }
            .padding(.horizontal, 20)
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: 12) { content() }
                    .scrollTargetLayout()
                    .padding(.horizontal, 20)
            }
            .scrollTargetBehavior(.viewAligned)
            .scrollIndicators(.hidden)
        }
    }
}

private struct UpcomingCard: View {
    let film: Film

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            RemoteImage(url: film.backdropURL)
                .frame(width: 280, height: 158)
                .clipShape(.rect(cornerRadius: 12, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.white.opacity(0.08)))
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
