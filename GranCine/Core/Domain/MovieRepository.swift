import Foundation

protocol MovieRepository: Sendable {
    func nowPlaying() async throws -> [Film]
    func upcoming() async throws -> [Film]
    func details(for film: Film) async throws -> Film
}
