import Foundation

enum TMDBMapper {
    private static let imageBase = "https://image.tmdb.org/t/p"
    private static let idPrefix = "tmdb-"

    static func tmdbID(of film: Film) -> String? {
        film.id.hasPrefix(idPrefix) ? String(film.id.dropFirst(idPrefix.count)) : nil
    }

    static func film(_ movie: TMDBDTO.Movie) -> Film {
        Film(
            id: "\(idPrefix)\(movie.id)",
            title: movie.title,
            overview: movie.overview,
            genres: (movie.genreIds ?? []).compactMap { genres[$0] },
            score: movie.voteAverage,
            releaseDate: movie.releaseDate.flatMap { dateParser.date(from: $0) },
            posterURL: image(movie.posterPath, size: "w500"),
            backdropURL: image(movie.backdropPath, size: "w1280"),
            pageURL: URL(string: "https://www.themoviedb.org/movie/\(movie.id)")
        )
    }

    static func merge(_ details: TMDBDTO.Details, into film: Film) -> Film {
        var out = film
        if !details.overview.isEmpty { out.overview = details.overview }
        out.tagline = details.tagline.flatMap { $0.isEmpty ? nil : $0 }
        out.runtime = details.runtime
        out.genres = details.genres.map(\.name)
        out.certification = details.releaseDates?.results
            .first { $0.country == "BR" }?
            .releaseDates.map(\.certification)
            .first { !$0.isEmpty }
        out.cast = (details.credits?.cast ?? []).prefix(12).map {
            CastMember(id: $0.id, name: $0.name, character: $0.character ?? "", photoURL: image($0.profilePath, size: "w185"))
        }
        out.director = details.credits?.crew.first { $0.job == "Director" }?.name
        out.trailerURL = trailer(in: details.videos?.results ?? [])
        out.logoURL = logo(in: details.images?.logos ?? [])
        out.isDetailed = true
        return out
    }

    private static func trailer(in videos: [TMDBDTO.Video]) -> URL? {
        let trailers = videos.filter { $0.site == "YouTube" && $0.type == "Trailer" }
        guard let key = (trailers.first { $0.language == "pt" } ?? trailers.first)?.key else { return nil }
        return URL(string: "https://www.youtube.com/watch?v=\(key)")
    }

    private static func logo(in logos: [TMDBDTO.Logo]) -> URL? {
        let best = logos.first { $0.language == "pt" } ?? logos.first { $0.language == "en" } ?? logos.first
        return image(best?.filePath, size: "w500")
    }

    private static func image(_ path: String?, size: String) -> URL? {
        path.flatMap { URL(string: "\(imageBase)/\(size)\($0)") }
    }

    private static let dateParser: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter
    }()

    private static let genres: [Int: String] = [
        28: "Ação", 12: "Aventura", 16: "Animação", 35: "Comédia", 80: "Crime",
        99: "Documentário", 18: "Drama", 10751: "Família", 14: "Fantasia", 36: "História",
        27: "Terror", 10402: "Música", 9648: "Mistério", 10749: "Romance",
        878: "Ficção científica", 10770: "Cinema TV", 53: "Thriller", 10752: "Guerra", 37: "Faroeste",
    ]
}
