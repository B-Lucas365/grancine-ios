import Foundation

struct TMDBClient: Sendable {
    enum Mode: Sendable {
        case direct(token: String)
        case proxy(URL)
    }

    let mode: Mode
    var session: URLSession = .shared

    static var fromBundle: TMDBClient {
        let token = (Bundle.main.object(forInfoDictionaryKey: "TMDBToken") as? String ?? "")
            .trimmingCharacters(in: .whitespaces)
        return TMDBClient(mode: token.isEmpty ? .proxy(URL(string: "https://grancine.vercel.app/api/tmdb")!) : .direct(token: token))
    }

    func get<T: Decodable>(_ path: String, query: [String: String] = [:]) async throws -> T {
        var request = URLRequest(url: url(for: path, query: query), timeoutInterval: 10)
        if case .direct(let token) = mode {
            request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")
        }
        let (data, response) = try await session.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        return try JSONDecoder().decode(T.self, from: data)
    }

    private func url(for path: String, query: [String: String]) -> URL {
        let base: URL = switch mode {
        case .direct: URL(string: "https://api.themoviedb.org/3")!
        case .proxy(let url): url
        }
        var url = base.appending(path: path)
        let items = [URLQueryItem(name: "language", value: "pt-BR")]
            + query.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
        url.append(queryItems: items)
        return url
    }
}
