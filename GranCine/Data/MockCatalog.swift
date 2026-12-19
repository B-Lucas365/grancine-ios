import Foundation

enum MockCatalog {
    static let films: [Film] = [
        film("horizonte", "Horizonte de Vidro", "Uma engenheira descobre que a cidade flutuante onde vive está afundando, e só ela parece perceber.", ["Ficção científica", "Drama"], "12", 128, 8.1, [0x07131F, 0x123B5C, 0x7FD3FF]),
        film("estacao", "A Última Estação", "No último trem da noite, seis desconhecidos percebem que a viagem não tem fim.", ["Suspense", "Mistério"], "14", 112, 7.6, [0x140B07, 0x4A2410, 0xF2A33A]),
        film("mare", "Maré Baixa", "Dois irmãos voltam à vila de pescadores onde cresceram para vender a casa da família.", ["Drama"], "12", 104, 7.9, [0x06141A, 0x0F3D46, 0x8FE3D2]),
        film("orbita", "Órbita", "Presa numa estação espacial, uma astronauta tenta voltar para casa antes que o oxigênio acabe.", ["Ficção científica", "Aventura"], "10", 121, 8.3, [0x05050C, 0x1B1A4A, 0xB7A6FF]),
        film("noite", "Noite Sem Fim", "Uma cidade onde o sol não nasce há 40 dias e um detetive que ainda acredita em amanhã.", ["Thriller", "Crime"], "16", 117, 7.4, [0x0D0507, 0x3B0D16, 0xFF5A6E]),
        film("relojoeiros", "Os Relojoeiros", "Uma família de relojoeiros guarda o segredo de como atrasar o tempo, mas só por um minuto.", ["Fantasia", "Família"], "L", 98, 8.0, [0x120D05, 0x4A3610, 0xF7C27A]),
    ]

    private static func film(_ id: String, _ title: String, _ overview: String, _ genres: [String], _ rating: String, _ runtime: Int, _ score: Double, _ palette: [UInt32]) -> Film {
        Film(id: id, title: title, overview: overview, genres: genres, rating: rating, runtime: runtime, score: score, year: 2026, posterURL: nil, backdropURL: nil, palette: palette)
    }
}
