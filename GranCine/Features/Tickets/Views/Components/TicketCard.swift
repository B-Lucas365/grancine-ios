import SwiftUI

struct TicketCard: View {
    let ticket: Ticket

    var body: some View {
        VStack(spacing: 0) {
            header
            details
            Perforation()
            pass
            if !ticket.items.isEmpty {
                Divider().overlay(Theme.hairline)
                items
            }
        }
        .background(Theme.raised, in: .rect(cornerRadius: 28, style: .continuous))
        .clipShape(.rect(cornerRadius: 28, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous).strokeBorder(Theme.hairline))
    }

    private var header: some View {
        Color.clear
            .frame(height: 170)
            .overlay { RemoteImage(url: ticket.backdropURL) }
            .overlay {
                LinearGradient(colors: [.clear, Theme.raised.opacity(0.6), Theme.raised], startPoint: .top, endPoint: .bottom)
            }
            .overlay(alignment: .bottomLeading) {
                VStack(alignment: .leading, spacing: 4) {
                    Label("GranCine", systemImage: "film.fill")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.accent)
                    Text(ticket.filmTitle)
                        .font(.title2.weight(.bold))
                        .lineLimit(2)
                }
                .padding(20)
            }
            .clipped()
    }

    private var details: some View {
        Grid(alignment: .leading, horizontalSpacing: 20, verticalSpacing: 16) {
            GridRow {
                Field(title: "Data", value: ticket.sessionStart.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated).locale(.ptBR)))
                Field(title: "Horário", value: ticket.sessionStart.formatted(.dateTime.hour().minute().locale(.ptBR)))
            }
            GridRow {
                Field(title: "Sala", value: "\(ticket.room)")
                Field(title: "Poltronas", value: ticket.seatList)
            }
            GridRow {
                Field(title: "Sessão", value: ticket.format)
                Field(title: "Ingressos", value: ticket.ticketSummary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
        .padding(.bottom, 20)
    }

    private var pass: some View {
        VStack(spacing: 12) {
            QRCodeView(payload: ticket.qrPayload)
                .padding(12)
                .background(.white, in: .rect(cornerRadius: 16, style: .continuous))
                .frame(width: 184, height: 184)
            Text(ticket.code)
                .font(.callout.weight(.semibold).monospaced())
                .tracking(3)
                .foregroundStyle(.secondary)
        }
        .padding(.vertical, 22)
        .frame(maxWidth: .infinity)
    }

    private var items: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Retire na bomboniere", systemImage: "bag.fill")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            ForEach(ticket.items, id: \.name) { item in
                HStack(spacing: 12) {
                    IconTile(symbol: item.symbol, tint: Theme.accent, size: 30)
                    Text(item.name)
                    Spacer()
                    Text("\(item.quantity)×").monospacedDigit().foregroundStyle(.secondary)
                }
                .font(.subheadline)
            }
        }
        .padding(20)
    }
}

private struct Field: View {
    let title: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title.uppercased())
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.headline)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

private struct Perforation: View {
    var body: some View {
        HStack(spacing: 0) {
            Circle().fill(Color.black).frame(width: 24, height: 24).offset(x: -12)
            Line()
                .stroke(Theme.hairline.opacity(3), style: StrokeStyle(lineWidth: 1.5, dash: [6, 6]))
                .frame(height: 1)
            Circle().fill(Color.black).frame(width: 24, height: 24).offset(x: 12)
        }
        .accessibilityHidden(true)
    }
}

private struct Line: Shape {
    func path(in rect: CGRect) -> Path {
        Path { path in
            path.move(to: CGPoint(x: rect.minX, y: rect.midY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        }
    }
}
