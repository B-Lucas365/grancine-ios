import RealityKit
import SwiftUI

struct SeatsView: View {
    let film: Film
    let showtime: Showtime

    @Environment(Checkout.self) private var checkout
    @State private var theater = TheaterController()
    private let occupied: Set<String>
    @State private var focused: String?
    @State private var feedback = 0
    @State private var denied = 0

    init(film: Film, showtime: Showtime) {
        self.film = film
        self.showtime = showtime
        occupied = TheaterLayout.occupied(session: showtime.sessionID(for: film))
    }

    var body: some View {
        ZStack {
            Theme.ink.ignoresSafeArea()
            RealityView { content in
                content.camera = .virtual
                let room = await theater.build(film: film, showtime: showtime, occupied: occupied, selected: checkout.seats)
                content.add(room)
                theater.start()
            }
            .ignoresSafeArea()
            .gesture(SpatialTapGesture().targetedToAnyEntity().onEnded { value in tap(value.entity.name) })
            .simultaneousGesture(DragGesture(minimumDistance: 8)
                .onChanged { theater.orbit(translation: $0.translation) }
                .onEnded { _ in theater.endGestures() })
            .simultaneousGesture(MagnifyGesture()
                .onChanged { theater.zoom(scale: $0.magnification) }
                .onEnded { _ in theater.endGestures() })
            .opacity(theater.isReady ? 1 : 0)
            .animation(.easeOut(duration: 0.6), value: theater.isReady)

            if !theater.isReady { ProgressView().controlSize(.large) }
        }
        .safeAreaInset(edge: .top) { header }
        .safeAreaInset(edge: .bottom) { panel }
        .toolbarBackground(.hidden, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
        .sensoryFeedback(.selection, trigger: feedback)
        .sensoryFeedback(.error, trigger: denied)
        .onAppear {
            checkout.start(film: film, showtime: showtime)
        }
    }


    private func tap(_ id: String) {
        guard TheaterLayout.seatByID[id] != nil, !occupied.contains(id) else { denied += 1; return }
        if let i = checkout.seats.firstIndex(of: id) {
            checkout.seats.remove(at: i)
            theater.setSeat(id, selected: false)
            focused = checkout.seats.last
        } else {
            guard checkout.seats.count < Checkout.maxSeats else { denied += 1; return }
            checkout.seats.append(id)
            theater.setSeat(id, selected: true)
            focused = id
        }
        feedback += 1
    }


    private var header: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(film.title).font(.headline).lineLimit(1)
                Text("\(showtime.time) · Sala \(showtime.room) · \(showtime.format)")
                    .font(.caption)
                    .foregroundStyle(Theme.muted)
            }
            Spacer()
            legend
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .glassEffect(.regular, in: .rect(cornerRadius: 20))
        .padding(.horizontal, 12)
    }

    private var legend: some View {
        HStack(spacing: 10) {
            dot(Color(hex: 0x8E1C26), "Livre")
            dot(Color(hex: 0x3A3335), "Ocupada")
            dot(Theme.accent, "Sua")
        }
        .font(.caption2)
        .foregroundStyle(Theme.muted)
    }

    private func dot(_ color: Color, _ label: String) -> some View {
        HStack(spacing: 4) {
            Circle().fill(color).frame(width: 8, height: 8)
            Text(label)
        }
    }

    private var panel: some View {
        VStack(spacing: 12) {
            if case .pov = theater.mode {
                Button {
                    theater.go(to: .overview)
                } label: {
                    Label("Voltar para a sala", systemImage: "arrow.uturn.backward")
                        .frame(maxWidth: .infinity, minHeight: 48)
                }
                .buttonStyle(.glass)
            } else if let id = focused {
                HStack {
                    Text(label(id)).font(.subheadline.weight(.semibold))
                    Spacer()
                    Button {
                        theater.go(to: .pov(id), duration: 1.4)
                    } label: {
                        Label("Ver da poltrona", systemImage: "eye")
                    }
                    .buttonStyle(.glass)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            } else {
                Text("Toque numa poltrona para escolher. Arraste para girar a sala.")
                    .font(.footnote)
                    .foregroundStyle(Theme.muted)
                    .multilineTextAlignment(.center)
            }

            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(checkout.seats.isEmpty ? "Nenhuma poltrona" : checkout.seats.joined(separator: ", "))
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                    Text(checkout.ticketsTotal.brl)
                        .font(.caption)
                        .foregroundStyle(Theme.muted)
                        .contentTransition(.numericText())
                }
                Spacer()
                Button {} label: {
                    Text("Continuar").font(.headline).padding(.horizontal, 12).frame(minHeight: 44)
                }
                .buttonStyle(.glassProminent)
                .disabled(checkout.seats.isEmpty)
            }
        }
        .padding(16)
        .glassEffect(.regular, in: .rect(cornerRadius: 26))
        .padding(.horizontal, 12)
        .animation(Theme.spring, value: focused)
        .animation(Theme.spring, value: checkout.seats)
        .animation(Theme.spring, value: theater.mode)
    }

    private func label(_ id: String) -> String {
        guard let s = TheaterLayout.seatByID[id] else { return id }
        return "Fila \(s.row) · Poltrona \(s.number)"
    }
}
