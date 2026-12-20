import SwiftUI

struct TicketDetailView: View {
    let ticket: Ticket

    var body: some View {
        ScrollView {
            TicketCard(ticket: ticket)
                .padding(16)
            Label("Apresente o QR code na entrada da sala.", systemImage: "qrcode.viewfinder")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.bottom, 24)
        }
        .navigationTitle("Ingresso")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ShareLink(item: "GranCine · \(ticket.filmTitle) · Sala \(ticket.room) · Poltronas \(ticket.seatList) · Código \(ticket.code)") {
                Image(systemName: "square.and.arrow.up")
            }
        }
    }
}
