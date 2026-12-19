import Foundation

enum TMDBClient {
    static let base = URL(string: "https://grancine.vercel.app/api/tmdb")!
    private static let img = "https://image.tmdb.org/t/p"

    static func nowPlaying() async throws -> [Film] {
        var url = base.appending(path: "movie/now_playing")
        url.append(queryItems: [
            .init(name: "language", value: "pt-BR"),
            .init(name: "region", value: "BR"),
            .init(name: "page", value: "1"),
        ])
        var request = URLRequest(url: url, timeoutInterval: 8)
        request.cachePolicy = .useProtocolCachePolicy
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        let page = try JSONDecoder().decode(Page.self, from: data)
        return page.results.filter { $0.poster_path != nil }.prefix(12).map(film)
    }

    private struct Page: Decodable { let results: [Movie] }

    private struct Movie: Decodable {
        let id: Int
        let title: String
        let overview: String
        let poster_path: String?
        let backdrop_path: String?
        let vote_average: Double?
        let genre_ids: [Int]?
        let release_date: String?
    }

    private static func film(_ m: Movie) -> Film {
        Film(
            id: "tmdb-\(m.id)",
            title: m.title,
            overview: m.overview,
            genres: (m.genre_ids ?? []).compactMap { genres[$0] },
            rating: nil,
            runtime: nil,
            score: m.vote_average,
            year: m.release_date.flatMap { Int($0.prefix(4)) },
            posterURL: m.poster_path.flatMap { URL(string: "\(img)/w500\($0)") },
            backdropURL: m.backdrop_path.flatMap { URL(string: "\(img)/w1280\($0)") },
            palette: [0x1A1412, 0x3A2418, 0xF2A33A]
        )
    }

    private static let genres: [Int: String] = [
        28: "Ação", 12: "Aventura", 16: "Animação", 35: "Comédia", 80: "Crime",
        99: "Documentário", 18: "Drama", 10751: "Família", 14: "Fantasia", 36: "História",
        27: "Terror", 10402: "Música", 9648: "Mistério", 10749: "Romance",
        878: "Ficção científica", 10770: "Cinema TV", 53: "Thriller", 10752: "Guerra", 37: "Faroeste",
    ]
}
