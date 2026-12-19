import SwiftUI

struct SearchView: View {
    @Environment(CatalogStore.self) private var catalog
    @State private var query = ""

    private var results: [Film] {
        let q = query.trimmingCharacters(in: .whitespaces)
        guard !q.isEmpty else { return catalog.all }
        return catalog.all.filter {
            $0.title.localizedStandardContains(q) || $0.genres.contains { $0.localizedStandardContains(q) }
        }
    }

    var body: some View {
        List(results) { film in
            NavigationLink(value: Route.film(film)) {
                HStack(spacing: 14) {
                    PosterView(film: film, radius: 8).frame(width: 52)
                    VStack(alignment: .leading, spacing: 3) {
                        Text(film.title).font(.headline).lineLimit(2)
                        Text(film.meta).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                    }
                }
            }
        }
        .listStyle(.plain)
        .overlay {
            if results.isEmpty { ContentUnavailableView.search(text: query) }
        }
        .navigationTitle("Buscar")
        .searchable(text: $query, prompt: "Filmes e gêneros")
    }
}
