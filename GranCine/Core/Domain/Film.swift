import Foundation

struct Film: Identifiable, Hashable, Sendable {
    let id: String
    var title: String
    var overview: String
    var tagline: String?
    var genres: [String]
    var certification: String?
    var runtime: Int?
    var score: Double?
    var releaseDate: Date?
    var posterURL: URL?
    var backdropURL: URL?
    var logoURL: URL?
    var cast: [CastMember] = []
    var director: String?
    var trailerURL: URL?
    var pageURL: URL?
    var isDetailed = false

    var year: Int? { releaseDate.map { Calendar.current.component(.year, from: $0) } }

    var duration: String? {
        guard let runtime, runtime > 0 else { return nil }
        return runtime >= 60 ? "\(runtime / 60)h \(runtime % 60)min" : "\(runtime)min"
    }

    var meta: String {
        [genres.prefix(2).joined(separator: ", "), year.map(String.init), duration]
            .compactMap { $0 }
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
    }
}

struct CastMember: Identifiable, Hashable, Sendable {
    let id: Int
    let name: String
    let character: String
    let photoURL: URL?
}
