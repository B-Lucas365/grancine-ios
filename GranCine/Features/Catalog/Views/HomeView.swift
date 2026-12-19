import SwiftUI

struct HomeView: View {
    @Environment(CatalogStore.self) private var catalog

    var body: some View {
        Group {
            switch catalog.state {
            case .idle, .loading:
                ProgressView().controlSize(.large)
            case .failed:
                failure
            case .loaded:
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
                HeroCarousel(films: catalog.featured)
                Shelf(title: "Em cartaz", subtitle: "Sessões a partir de hoje") {
                    ForEach(catalog.inTheaters) { film in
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

    private var failure: some View {
        ContentUnavailableView {
            Label("Sem conexão", systemImage: "wifi.slash")
        } description: {
            Text("Não foi possível carregar os filmes em cartaz.")
        } actions: {
            Button("Tentar de novo") { Task { await catalog.load() } }
                .buttonStyle(.glassProminent)
        }
    }
}
