import SwiftUI

struct PurchaseConfirmationView: View {
    let ticket: Ticket
    let onShowTicket: () -> Void
    let onDone: () -> Void

    @State private var appeared = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 66))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, .green)
                    .symbolEffect(.bounce, value: appeared)
                    .padding(.top, 24)
                Text("Compra confirmada")
                    .font(.largeTitle.weight(.bold))
                Text("Seu ingresso já está em Ingressos. Apresente o QR code na entrada da sala.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 24)
                TicketCard(ticket: ticket)
                    .padding(.top, 12)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 40)
            }
            .padding(16)
        }
        .safeAreaBar(edge: .bottom) {
            VStack(spacing: 10) {
                Button(action: onShowTicket) {
                    Label("Ver em Ingressos", systemImage: "ticket.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 50)
                }
                .buttonStyle(.glassProminent)
                Button(action: onDone) {
                    Text("Voltar ao início")
                        .font(.headline)
                        .frame(maxWidth: .infinity, minHeight: 44)
                }
                .buttonStyle(.glass)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
        }
        .background(Color.black)
        .onAppear {
            withAnimation(.spring(duration: 0.7, bounce: 0.25).delay(0.15)) { appeared = true }
        }
    }
}
