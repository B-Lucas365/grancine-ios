import SwiftUI

struct FilmDetailView: View {
    @Environment(CatalogStore.self) private var catalog
    @Environment(Router.self) private var router
    @State private var film: Film
    @State private var showingSessions = false

    init(film: Film) {
        _film = State(initialValue: film)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                DetailHeader(film: film) { showingSessions = true }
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
        .sheet(isPresented: $showingSessions) {
            SessionSheet(film: film) { showtime in
                showingSessions = false
                router.push(.seats(film, showtime))
            }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: showingSessions)
        .task { film = await catalog.details(for: film) }
    }
}
