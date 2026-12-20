import SwiftUI

struct CheckoutView: View {
    @Environment(Router.self) private var router
    @Environment(TicketStore.self) private var store
    @Environment(AppNavigation.self) private var navigation
    @Bindable var booking: Booking

    @State private var isPaying = false
    @State private var purchased: Ticket?

    var body: some View {
        List {
            Section { SessionSummary(booking: booking) }
            ticketsSection
            snacksSection
            paymentSection
            totalSection
        }
        .listStyle(.insetGrouped)
        .contentMargins(.bottom, 24, for: .scrollContent)
        .safeAreaBar(edge: .bottom) { payButton }
        .navigationTitle("Pagamento")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .sensoryFeedback(.success, trigger: purchased?.id)
        .fullScreenCover(item: $purchased) { ticket in
            PurchaseConfirmationView(ticket: ticket, onShowTicket: { finish(showing: ticket.id) }, onDone: { finish(showing: nil) })
        }
        #if DEBUG
        .task {
            if CommandLine.arguments.contains("-autopay") { pay() }
        }
        #endif
    }

    private var ticketsSection: some View {
        Section {
            LabeledContent("Poltronas", value: booking.seatList)
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Meia-entrada")
                    Text(booking.halfPriceCount == 0 ? "Nenhuma" : "\(booking.halfPriceCount) de \(booking.seats.count)")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                QuantityStepper(label: "Meia-entrada", value: booking.halfPriceCount, range: 0...booking.seats.count) {
                    booking.halfPriceCount = $0
                }
            }
        } header: {
            Text("Ingressos")
        } footer: {
            Text("Estudantes, professores, maiores de 60 anos e PCD. Apresente o documento na entrada.")
        }
    }

    private var snacksSection: some View {
        Section("Bomboniere") {
            if booking.snackLines.isEmpty {
                Button {
                    router.path.removeLast()
                } label: {
                    Label("Adicionar pipoca e bebidas", systemImage: "plus.circle.fill")
                }
            } else {
                ForEach(booking.snackLines, id: \.snack.id) { line in
                    HStack(spacing: 12) {
                        IconTile(symbol: line.snack.symbol, tint: line.snack.category.tint, size: 30)
                        Text(line.snack.name)
                        Spacer()
                        Text("\(line.quantity)×  \((line.snack.price * Decimal(line.quantity)).brl)")
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                }
                Button("Editar itens") { router.path.removeLast() }
            }
        }
    }

    private var paymentSection: some View {
        Section {
            ForEach(PaymentMethod.allCases) { method in
                Button {
                    booking.payment = method
                } label: {
                    HStack(spacing: 12) {
                        IconTile(symbol: method.symbol, tint: method.tint, foreground: method.iconColor, size: 30)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(method.title).foregroundStyle(.primary)
                            Text(method.detail).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        if booking.payment == method {
                            Image(systemName: "checkmark")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(Theme.accent)
                                .transition(.scale.combined(with: .opacity))
                        }
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(booking.payment == method ? .isSelected : [])
            }
        } header: {
            Text("Forma de pagamento")
        } footer: {
            Label("Ambiente de demonstração: nenhum valor é cobrado.", systemImage: "lock.fill")
        }
        .animation(.snappy, value: booking.payment)
        .sensoryFeedback(.selection, trigger: booking.payment)
    }

    private var totalSection: some View {
        Section {
            LabeledContent("Ingressos", value: booking.ticketsTotal.brl)
            LabeledContent("Bomboniere", value: booking.snacksTotal.brl)
            LabeledContent {
                Text(booking.total.brl).font(.headline).foregroundStyle(.primary)
            } label: {
                Text("Total").font(.headline)
            }
        }
        .monospacedDigit()
    }

    private var payButton: some View {
        Button(action: pay) {
            HStack(spacing: 8) {
                if isPaying {
                    ProgressView().tint(.black)
                } else {
                    Image(systemName: booking.payment.symbol)
                }
                Text(isPaying ? "Processando" : "Pagar \(booking.total.brl)")
                    .contentTransition(.numericText())
            }
            .font(.headline)
            .frame(maxWidth: .infinity, minHeight: 50)
        }
        .buttonStyle(.glassProminent)
        .disabled(isPaying)
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }

    private func pay() {
        guard !isPaying else { return }
        isPaying = true
        Task {
            try? await Task.sleep(for: .seconds(1.6))
            let ticket = Ticket(booking: booking)
            store.add(ticket)
            isPaying = false
            purchased = ticket
        }
    }

    private func finish(showing ticketID: UUID?) {
        purchased = nil
        Task {
            try? await Task.sleep(for: .milliseconds(350))
            router.path.removeAll()
            if let ticketID { navigation.showTicket(ticketID) }
        }
    }
}

private struct SessionSummary: View {
    let booking: Booking

    var body: some View {
        HStack(spacing: 14) {
            RemoteImage(url: booking.film.posterURL)
                .frame(width: 60, height: 90)
                .clipShape(.rect(cornerRadius: 10, style: .continuous))
            VStack(alignment: .leading, spacing: 5) {
                Text(booking.film.title).font(.headline).lineLimit(2)
                Group {
                    Label("\(booking.showtime.dayLabel), \(booking.showtime.time)", systemImage: "calendar")
                    Label("Sala \(booking.showtime.room) · \(booking.showtime.format.rawValue)", systemImage: booking.showtime.format.symbol)
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
