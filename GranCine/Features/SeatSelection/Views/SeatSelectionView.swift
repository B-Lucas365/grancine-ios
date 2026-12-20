import RealityKit
import SwiftUI

struct SeatSelectionView: View {
    @State private var model: SeatSelectionModel

    init(film: Film, showtime: Showtime) {
        _model = State(initialValue: SeatSelectionModel(film: film, showtime: showtime))
    }

    private var inSeatView: Bool {
        if case .seatView = model.mode { return true }
        return false
    }

    var body: some View {
        GeometryReader { proxy in
            RealityView { content in
                content.camera = .virtual
                content.add(model.scene.root)
            }
            .gesture(SpatialTapGesture().onEnded { model.tap(at: $0.location, in: proxy.size) })
            .simultaneousGesture(DragGesture(minimumDistance: 6)
                .onChanged { value in
                    if inSeatView {
                        model.scene.camera.lookAround(by: value.translation)
                    } else if model.presentation == .plan {
                        model.scene.camera.panOverhead(by: value.translation, viewWidth: proxy.size.width)
                    } else {
                        model.scene.camera.dragMap(by: value.translation)
                    }
                }
                .onEnded { _ in model.scene.camera.endGesture() })
            .simultaneousGesture(MagnifyGesture()
                .onChanged { value in
                    guard !inSeatView else { return }
                    if model.presentation == .plan {
                        model.scene.camera.zoomOverhead(by: value.magnification)
                    } else {
                        model.scene.camera.zoomMap(by: value.magnification)
                    }
                }
                .onEnded { _ in model.scene.camera.endGesture() })
        }
        .ignoresSafeArea()
        .background(Color(hex: 0x0B0C0E))
        .opacity(model.phase == .ready ? 1 : 0)
        .overlay { overlayForPhase }
        .safeAreaBar(edge: .top) {
            if inSeatView, let seat = model.focusedSeat {
                SeatViewHeader(seat: seat, isIdeal: model.insight(for: seat)?.isIdealView ?? false) { model.showMap() }
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
        }
        .safeAreaBar(edge: .bottom) {
            if model.phase == .ready, let map = model.map {
                Group {
                    if inSeatView, let seat = model.focusedSeat {
                        SeatViewPanel(model: model, seat: seat, state: map.state(of: seat.id))
                    } else {
                        VStack(alignment: .trailing, spacing: 10) {
                            if model.presentation == .plan {
                                ZoomControl(camera: model.scene.camera)
                                    .padding(.trailing, 14)
                                    .transition(.scale(0.8, anchor: .trailing).combined(with: .opacity))
                            }
                            MapPanel(model: model, map: map)
                        }
                        .animation(.smooth, value: model.presentation)
                    }
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.smooth(duration: 0.4), value: model.mode)
        .animation(.easeOut(duration: 0.6), value: model.phase)
        .navigationTitle("Sala \(model.showtime.room)")
        .navigationSubtitle("\(model.film.title) · \(model.showtime.format.rawValue) · \(model.showtime.dayLabel), \(model.showtime.time)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(inSeatView ? .hidden : .visible, for: .navigationBar)
        .toolbar {
            ToolbarItemGroup(placement: .topBarTrailing) {
                Button {
                    model.toggleHouseLights()
                } label: {
                    Image(systemName: model.houseLightsOn ? "sun.max.fill" : "moon.stars.fill")
                        .contentTransition(.symbolEffect(.replace))
                }
                .accessibilityLabel(model.houseLightsOn ? "Apagar as luzes da sala" : "Acender as luzes da sala")
                Button {
                    model.toggleNumbers()
                } label: {
                    Image(systemName: model.showsNumbers ? "number.square.fill" : "number.square")
                        .contentTransition(.symbolEffect(.replace))
                }
                .accessibilityLabel(model.showsNumbers ? "Ocultar numeração das poltronas" : "Mostrar numeração das poltronas")
                Button {
                    model.setPresentation(model.presentation == .room ? .plan : .room)
                } label: {
                    Image(systemName: model.presentation == .room ? "view.2d" : "view.3d")
                        .contentTransition(.symbolEffect(.replace))
                }
                .accessibilityLabel(model.presentation == .room ? "Ver a sala de cima" : "Ver a sala em 3D")
            }
        }
        .disabled(model.phase != .ready)
        .sensoryFeedback(.selection, trigger: model.feedback)
        .sensoryFeedback(.error, trigger: model.rejection)
        .task { await model.load() }
    }

    @ViewBuilder
    private var overlayForPhase: some View {
        switch model.phase {
        case .loading:
            ProgressView("Preparando a sala").controlSize(.large)
        case .failed:
            ContentUnavailableView("Não foi possível abrir a sala", systemImage: "exclamationmark.triangle")
        case .ready:
            EmptyView()
        }
    }
}
