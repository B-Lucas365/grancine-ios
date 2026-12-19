import SwiftUI

struct TicketsView: View {
    var body: some View {
        ContentUnavailableView {
            Label("Nenhum ingresso", systemImage: "ticket")
        } description: {
            Text("Os ingressos que você comprar aparecem aqui, prontos para apresentar na entrada.")
        }
        .navigationTitle("Ingressos")
    }
}
