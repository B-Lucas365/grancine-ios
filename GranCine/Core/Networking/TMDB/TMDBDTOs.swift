import Foundation

enum TMDBDTO {
    struct Page: Decodable {
        let results: [Movie]
    }

    struct Movie: Decodable {
        let id: Int
        let title: String
        let overview: String
        let posterPath: String?
        let backdropPath: String?
        let voteAverage: Double?
        let genreIds: [Int]?
        let releaseDate: String?

        enum CodingKeys: String, CodingKey {
            case id, title, overview
            case posterPath = "poster_path"
            case backdropPath = "backdrop_path"
            case voteAverage = "vote_average"
            case genreIds = "genre_ids"
            case releaseDate = "release_date"
        }
    }

    struct Details: Decodable {
        let overview: String
        let tagline: String?
        let runtime: Int?
        let genres: [Genre]
        let credits: Credits?
        let videos: Videos?
        let images: Images?
        let releaseDates: ReleaseDates?

        enum CodingKeys: String, CodingKey {
            case overview, tagline, runtime, genres, credits, videos, images
            case releaseDates = "release_dates"
        }
    }

    struct Genre: Decodable { let name: String }

    struct Credits: Decodable {
        let cast: [Cast]
        let crew: [Crew]
    }

    struct Cast: Decodable {
        let id: Int
        let name: String
        let character: String?
        let profilePath: String?

        enum CodingKeys: String, CodingKey {
            case id, name, character
            case profilePath = "profile_path"
        }
    }

    struct Crew: Decodable {
        let name: String
        let job: String
    }

    struct Videos: Decodable { let results: [Video] }

    struct Video: Decodable {
        let key: String
        let site: String
        let type: String
        let language: String?

        enum CodingKeys: String, CodingKey {
            case key, site, type
            case language = "iso_639_1"
        }
    }

    struct Images: Decodable { let logos: [Logo] }

    struct Logo: Decodable {
        let filePath: String
        let language: String?

        enum CodingKeys: String, CodingKey {
            case filePath = "file_path"
            case language = "iso_639_1"
        }
    }

    struct ReleaseDates: Decodable { let results: [Country] }

    struct Country: Decodable {
        let country: String
        let releaseDates: [Release]

        enum CodingKeys: String, CodingKey {
            case country = "iso_3166_1"
            case releaseDates = "release_dates"
        }
    }

    struct Release: Decodable { let certification: String }
}
