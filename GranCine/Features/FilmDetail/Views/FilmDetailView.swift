import SwiftUI

struct FilmDetailView: View {
    @Environment(CatalogStore.self) private var catalog
    @State private var film: Film

    init(film: Film) {
        _film = State(initialValue: film)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                DetailHeader(film: film)
                OverviewSection(film: film)
                if !film.cast.isEmpty { CastSection(cast: film.cast) }
                InformationSection(film: film)
            }
            .padding(.bottom, 40)
        }
        .ignoresSafeArea(edges: .top)
        .scrollIndicators(.hidden)
        .background(.black)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            if let url = film.pageURL {
                ToolbarItem(placement: .topBarTrailing) {
                    ShareLink(item: url, subject: Text(film.title)) {
                        Image(systemName: "square.and.arrow.up")
                    }
                }
            }
        }
        .task { film = await catalog.details(for: film) }
    }
}
