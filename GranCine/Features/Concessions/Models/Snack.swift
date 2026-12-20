import SwiftUI

struct Snack: Identifiable, Hashable, Sendable {
    enum Category: String, CaseIterable, Identifiable, Sendable {
        case combos = "Combos"
        case popcorn = "Pipoca"
        case drinks = "Bebidas"
        case sweets = "Doces e salgados"

        var id: Self { self }

        var symbol: String {
            switch self {
            case .combos: "takeoutbag.and.cup.and.straw.fill"
            case .popcorn: "popcorn.fill"
            case .drinks: "waterbottle.fill"
            case .sweets: "birthday.cake.fill"
            }
        }

        var tint: Color {
            switch self {
            case .combos: .orange
            case .popcorn: .yellow
            case .drinks: .cyan
            case .sweets: .pink
            }
        }
    }

    let id: String
    let name: String
    let detail: String
    let price: Decimal
    let category: Category
    let symbol: String

    static let menu: [Snack] = [
        Snack(id: "combo-solo", name: "Combo Solo", detail: "Pipoca média e bebida de 500 ml.", price: 34, category: .combos, symbol: "takeoutbag.and.cup.and.straw.fill"),
        Snack(id: "combo-dupla", name: "Combo Dupla", detail: "Pipoca grande e duas bebidas de 500 ml.", price: 54, category: .combos, symbol: "person.2.fill"),
        Snack(id: "pipoca-p", name: "Pipoca pequena", detail: "Salgada, feita na hora.", price: 19, category: .popcorn, symbol: "popcorn"),
        Snack(id: "pipoca-m", name: "Pipoca média", detail: "Salgada ou doce. Ideal para um.", price: 25, category: .popcorn, symbol: "popcorn.fill"),
        Snack(id: "pipoca-g", name: "Pipoca grande", detail: "Para dividir. Ou não.", price: 31, category: .popcorn, symbol: "popcorn.circle.fill"),
        Snack(id: "refri", name: "Refrigerante", detail: "500 ml, com ou sem açúcar.", price: 12, category: .drinks, symbol: "bubbles.and.sparkles.fill"),
        Snack(id: "agua", name: "Água mineral", detail: "500 ml, com ou sem gás.", price: 7, category: .drinks, symbol: "waterbottle.fill"),
        Snack(id: "cha", name: "Chá gelado", detail: "Pêssego ou limão, 450 ml.", price: 11, category: .drinks, symbol: "leaf.fill"),
        Snack(id: "chocolate", name: "Chocolate ao leite", detail: "Barra de 90 g.", price: 10, category: .sweets, symbol: "rectangle.split.3x3.fill"),
        Snack(id: "gomas", name: "Balas de goma", detail: "Sortidas, 120 g.", price: 9, category: .sweets, symbol: "circle.hexagongrid.fill"),
        Snack(id: "nachos", name: "Nachos", detail: "Com molho de queijo quente.", price: 24, category: .sweets, symbol: "flame.fill"),
    ]

    static func items(in category: Category) -> [Snack] { menu.filter { $0.category == category } }

    static func find(_ id: String) -> Snack? { menu.first { $0.id == id } }
}
