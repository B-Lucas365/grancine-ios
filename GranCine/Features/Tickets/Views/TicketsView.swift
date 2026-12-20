import SwiftUI

struct TicketsView: View {
    @Environment(TicketStore.self) private var store

    var body: some View {
        Group {
            if store.tickets.isEmpty {
                ContentUnavailableView {
                    Label("Nenhum ingresso", systemImage: "ticket")
                } description: {
                    Text("Os ingressos que você comprar aparecem aqui, prontos para apresentar na entrada.")
                }
            } else {
                List {
                    section("Próximas sessões", store.upcoming)
                    section("Anteriores", store.past)
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("Ingressos")
        .navigationDestination(for: UUID.self) { id in
            if let ticket = store.ticket(id) {
                TicketDetailView(ticket: ticket)
            }
        }
    }

    @ViewBuilder
    private func section(_ title: String, _ tickets: [Ticket]) -> some View {
        if !tickets.isEmpty {
            Section(title) {
                ForEach(tickets) { ticket in
                    NavigationLink(value: ticket.id) { TicketRow(ticket: ticket) }
                        .swipeActions {
                            Button(role: .destructive) { store.remove(ticket.id) } label: {
                                Label("Apagar", systemImage: "trash")
                            }
                        }
                }
            }
        }
    }
}
