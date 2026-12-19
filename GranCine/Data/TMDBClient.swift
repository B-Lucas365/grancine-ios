import Foundation

enum TMDBClient {
    private static let token = (Bundle.main.object(forInfoDictionaryKey: "TMDBToken") as? String ?? "")
        .trimmingCharacters(in: .whitespaces)
    private static let directBase = URL(string: "https://api.themoviedb.org/3")!
    private static let proxyBase = URL(string: "https://grancine.vercel.app/api/tmdb")!
    private static let img = "https://image.tmdb.org/t/p"

    static func nowPlaying() async throws -> [Film] {
        let page: Page = try await get("movie/now_playing", ["region": "BR", "page": "1"])
        return page.results.filter { $0.poster_path != nil && $0.backdrop_path != nil }.map(film)
    }

    static func upcoming() async throws -> [Film] {
        let page: Page = try await get("movie/upcoming", ["region": "BR", "page": "1"])
        let today = Calendar.current.startOfDay(for: .now)
        return page.results
            .filter { $0.backdrop_path != nil }
            .map(film)
            .filter { ($0.releaseDate ?? .distantPast) >= today }
            .sorted { ($0.releaseDate ?? .distantFuture) < ($1.releaseDate ?? .distantFuture) }
    }

    static func details(_ film: Film) async throws -> Film {
        guard film.id.hasPrefix("tmdb-") else { return film }
        let d: Details = try await get("movie/\(film.id.dropFirst(5))", [
            "append_to_response": "credits,videos,images,release_dates",
            "include_image_language": "pt,en,null",
            "include_video_language": "pt,en",
        ])
        var out = film
        out.tagline = d.tagline?.isEmpty == false ? d.tagline : nil
        out.runtime = d.runtime
        out.genres = d.genres.map(\.name)
        if !d.overview.isEmpty { out.overview = d.overview }
        out.certification = d.release_dates?.results.first { $0.iso_3166_1 == "BR" }?
            .release_dates.map(\.certification).first { !$0.isEmpty }
        out.cast = (d.credits?.cast ?? []).prefix(12).map {
            CastMember(id: $0.id, name: $0.name, character: $0.character ?? "", photoURL: $0.profile_path.flatMap { URL(string: "\(img)/w185\($0)") })
        }
        out.director = d.credits?.crew.first { $0.job == "Director" }?.name
        let videos = (d.videos?.results ?? []).filter { $0.site == "YouTube" && $0.type == "Trailer" }
        out.trailerKey = (videos.first { $0.iso_639_1 == "pt" } ?? videos.first)?.key
        let logos = d.images?.logos ?? []
        if let logo = logos.first(where: { $0.iso_639_1 == "pt" }) ?? logos.first(where: { $0.iso_639_1 == "en" }) ?? logos.first {
            out.logoURL = URL(string: "\(img)/w500\(logo.file_path)")
        }
        out.isDetailed = true
        return out
    }

    private static func get<T: Decodable>(_ path: String, _ query: [String: String]) async throws -> T {
        let direct = !token.isEmpty
        var url = (direct ? directBase : proxyBase).appending(path: path)
        url.append(queryItems: [URLQueryItem(name: "language", value: "pt-BR")] + query.map { URLQueryItem(name: $0.key, value: $0.value) })
        var request = URLRequest(url: url, timeoutInterval: 10)
        if direct { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else { throw URLError(.badServerResponse) }
        return try JSONDecoder().decode(T.self, from: data)
    }

    private static let dateParser: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = "yyyy-MM-dd"
        return f
    }()

    private static func film(_ m: Movie) -> Film {
        Film(
            id: "tmdb-\(m.id)",
            title: m.title,
            overview: m.overview,
            genres: (m.genre_ids ?? []).compactMap { genres[$0] },
            score: m.vote_average,
            releaseDate: m.release_date.flatMap { dateParser.date(from: $0) },
            posterURL: m.poster_path.flatMap { URL(string: "\(img)/w500\($0)") },
            backdropURL: m.backdrop_path.flatMap { URL(string: "\(img)/w1280\($0)") }
        )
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

    private struct Details: Decodable {
        struct Named: Decodable { let name: String }
        struct Credits: Decodable { let cast: [Cast]; let crew: [Crew] }
        struct Cast: Decodable { let id: Int; let name: String; let character: String?; let profile_path: String? }
        struct Crew: Decodable { let name: String; let job: String }
        struct Videos: Decodable { let results: [Video] }
        struct Video: Decodable { let key: String; let site: String; let type: String; let iso_639_1: String? }
        struct Images: Decodable { let logos: [Logo] }
        struct Logo: Decodable { let file_path: String; let iso_639_1: String? }
        struct Releases: Decodable { let results: [Country] }
        struct Country: Decodable { let iso_3166_1: String; let release_dates: [Release] }
        struct Release: Decodable { let certification: String }

        let overview: String
        let tagline: String?
        let runtime: Int?
        let genres: [Named]
        let credits: Credits?
        let videos: Videos?
        let images: Images?
        let release_dates: Releases?
    }

    private static let genres: [Int: String] = [
        28: "Ação", 12: "Aventura", 16: "Animação", 35: "Comédia", 80: "Crime",
        99: "Documentário", 18: "Drama", 10751: "Família", 14: "Fantasia", 36: "História",
        27: "Terror", 10402: "Música", 9648: "Mistério", 10749: "Romance",
        878: "Ficção científica", 10770: "Cinema TV", 53: "Thriller", 10752: "Guerra", 37: "Faroeste",
    ]
}
