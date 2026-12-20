import SwiftUI

struct TicketRow: View {
    let ticket: Ticket

    var body: some View {
        HStack(spacing: 14) {
            RemoteImage(url: ticket.posterURL)
                .frame(width: 56, height: 84)
                .clipShape(.rect(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 5) {
                Text(ticket.filmTitle)
                    .font(.headline)
                    .lineLimit(2)
                Group {
                    Label(ticket.sessionStart.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).hour().minute().locale(.ptBR)), systemImage: "calendar")
                    Label("Sala \(ticket.room) · \(ticket.seatList)", systemImage: "chair.lounge.fill")
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .labelStyle(TicketLabelStyle())
            }
        }
        .padding(.vertical, 4)
    }
}

private struct TicketLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            configuration.icon.font(.caption).frame(width: 16)
            configuration.title
        }
    }
}
