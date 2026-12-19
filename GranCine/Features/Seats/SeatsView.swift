import RealityKit
import SwiftUI

struct SeatsView: View {
    let film: Film
    let showtime: Showtime
    private let occupied: Set<String>

    @Environment(Checkout.self) private var checkout
    @State private var theater = TheaterController()
    @State private var focused: String?
    @State private var tapped = 0
    @State private var denied = 0

    init(film: Film, showtime: Showtime) {
        self.film = film
        self.showtime = showtime
        occupied = TheaterLayout.occupied(session: showtime.sessionID(for: film))
    }

    var body: some View {
        RealityView { content in
            content.camera = .virtual
            let room = await theater.build(film: film, showtime: showtime, occupied: occupied, selected: checkout.seats)
            content.add(room)
            theater.start()
        }
        .gesture(SpatialTapGesture().targetedToAnyEntity().onEnded { tap($0.entity.name) })
        .simultaneousGesture(DragGesture(minimumDistance: 6)
            .onChanged { theater.orbit(translation: $0.translation) }
            .onEnded { _ in theater.endGestures() })
        .simultaneousGesture(MagnifyGesture()
            .onChanged { theater.zoom(scale: $0.magnification) }
            .onEnded { _ in theater.endGestures() })
        .background(.black)
        .ignoresSafeArea()
        .opacity(theater.isReady ? 1 : 0)
        .overlay { if !theater.isReady { ProgressView().controlSize(.large) } }
        .animation(.easeOut(duration: 0.8), value: theater.isReady)
        .safeAreaBar(edge: .top) { legend }
        .safeAreaBar(edge: .bottom) { bottomBar }
        .navigationTitle(film.title)
        .navigationSubtitle("\(showtime.dayLabel) · \(showtime.time) · Sala \(showtime.room)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(.hidden, for: .tabBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Text("\(showtime.format) · \(TheaterLayout.seats.count - occupied.count) lugares livres")
                    Button("Visão geral da sala", systemImage: "square.grid.3x3.topleft.filled") { theater.go(to: .overview) }
                    if let id = focused {
                        Button("Ver da poltrona \(id)", systemImage: "eye") { theater.go(to: .pov(id), duration: 1.6) }
                    }
                } label: {
                    Image(systemName: "ellipsis")
                }
            }
        }
        .sensoryFeedback(.selection, trigger: tapped)
        .sensoryFeedback(.error, trigger: denied)
        .onAppear { checkout.start(film: film, showtime: showtime) }
        #if DEBUG
        .task {
            let args = CommandLine.arguments
            guard let i = args.firstIndex(of: "-seat"), args.indices.contains(i + 1) else { return }
            try? await Task.sleep(for: .seconds(4))
            let free = TheaterLayout.seats.map(\.id).filter { !occupied.contains($0) }
            free.filter { $0.hasPrefix("F") }.prefix(2).forEach(tap)
            if args[i + 1] == "pov", let id = focused {
                try? await Task.sleep(for: .seconds(1))
                theater.go(to: .pov(id), duration: 1.6)
            }
        }
        #endif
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
        tapped += 1
    }

    private func remove(_ id: String) {
        checkout.seats.removeAll { $0 == id }
        theater.setSeat(id, selected: false)
        if focused == id { focused = checkout.seats.last }
        tapped += 1
    }

    private var legend: some View {
        HStack(spacing: 14) {
            legendItem("Livre", Color(hex: 0x8A1622))
            legendItem("Ocupada", Color(hex: 0x4A4446))
            legendItem("Sua", Theme.accent)
        }
        .font(.caption.weight(.medium))
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .glassEffect(.regular, in: .capsule)
        .padding(.top, 4)
    }

    private func legendItem(_ title: String, _ color: Color) -> some View {
        Label {
            Text(title)
        } icon: {
            Image(systemName: "chair.fill").foregroundStyle(color)
        }
    }

    @ViewBuilder
    private var bottomBar: some View {
        GlassEffectContainer(spacing: 12) {
            VStack(spacing: 12) {
                if case .pov = theater.mode {
                    Button {
                        theater.go(to: .overview)
                    } label: {
                        Label("Voltar para a sala", systemImage: "arrow.down.right.and.arrow.up.left")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 6)
                            .frame(minHeight: 40)
                    }
                    .buttonStyle(.glass)
                    .transition(.scale.combined(with: .opacity))
                } else if let id = focused, let seat = TheaterLayout.seatByID[id] {
                    Button {
                        theater.go(to: .pov(id), duration: 1.6)
                    } label: {
                        Label("Ver a tela da fila \(seat.row), poltrona \(seat.number)", systemImage: "eye")
                            .font(.subheadline.weight(.semibold))
                            .padding(.horizontal, 6)
                            .frame(minHeight: 40)
                    }
                    .buttonStyle(.glass)
                    .transition(.scale.combined(with: .opacity))
                }

                VStack(alignment: .leading, spacing: 12) {
                    if checkout.seats.isEmpty {
                        Label("Toque numa poltrona para escolher. Arraste para girar e pince para aproximar.", systemImage: "hand.tap")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    } else {
                        ScrollView(.horizontal) {
                            HStack(spacing: 8) {
                                ForEach(checkout.seats, id: \.self) { id in
                                    Button { remove(id) } label: {
                                        HStack(spacing: 4) {
                                            Text(id).font(.subheadline.weight(.semibold).monospacedDigit())
                                            Image(systemName: "xmark").font(.caption2.weight(.bold)).foregroundStyle(.secondary)
                                        }
                                        .padding(.horizontal, 12)
                                        .frame(height: 32)
                                        .background(Theme.accent.opacity(0.18), in: .capsule)
                                        .overlay(Capsule().strokeBorder(Theme.accent.opacity(0.5)))
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityLabel("Remover poltrona \(id)")
                                }
                            }
                        }
                        .scrollIndicators(.hidden)
                    }
                    HStack {
                        VStack(alignment: .leading, spacing: 0) {
                            Text(checkout.ticketsTotal.brl)
                                .font(.title3.weight(.bold).monospacedDigit())
                                .contentTransition(.numericText())
                            Text(checkout.seats.isEmpty ? "Nenhuma poltrona" : checkout.seats.count == 1 ? "1 ingresso · inteira" : "\(checkout.seats.count) ingressos · inteira")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button {} label: {
                            Text("Continuar").font(.headline).padding(.horizontal, 14).frame(minHeight: 44)
                        }
                        .buttonStyle(.glassProminent)
                        .disabled(checkout.seats.isEmpty)
                    }
                }
                .padding(16)
                .glassEffect(.regular, in: .rect(cornerRadius: 28, style: .continuous))
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 4)
        }
        .animation(.smooth(duration: 0.35), value: focused)
        .animation(.smooth(duration: 0.35), value: checkout.seats)
        .animation(.smooth(duration: 0.35), value: theater.mode)
    }
}
