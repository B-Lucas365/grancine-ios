import Foundation

struct TMDBMovieRepository: MovieRepository {
    private let client: TMDBClient
    private let calendar = Calendar.current

    init(client: TMDBClient = .fromBundle) {
        self.client = client
    }

    func nowPlaying() async throws -> [Film] {
        let page: TMDBDTO.Page = try await client.get("movie/now_playing", query: ["region": "BR", "page": "1"])
        return page.results
            .filter { $0.posterPath != nil && $0.backdropPath != nil }
            .map(TMDBMapper.film)
    }

    func upcoming() async throws -> [Film] {
        let page: TMDBDTO.Page = try await client.get("movie/upcoming", query: ["region": "BR", "page": "1"])
        let today = calendar.startOfDay(for: .now)
        return page.results
            .filter { $0.backdropPath != nil }
            .map(TMDBMapper.film)
            .filter { ($0.releaseDate ?? .distantPast) >= today }
            .sorted { ($0.releaseDate ?? .distantFuture) < ($1.releaseDate ?? .distantFuture) }
    }

    func details(for film: Film) async throws -> Film {
        guard let id = TMDBMapper.tmdbID(of: film) else { return film }
        let details: TMDBDTO.Details = try await client.get("movie/\(id)", query: [
            "append_to_response": "credits,videos,images,release_dates",
            "include_image_language": "pt,en,null",
            "include_video_language": "pt,en",
        ])
        return TMDBMapper.merge(details, into: film)
    }
}
