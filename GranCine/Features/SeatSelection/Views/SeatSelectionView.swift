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
                    } else {
                        model.scene.camera.dragMap(by: value.translation)
                    }
                }
                .onEnded { _ in model.scene.camera.endGesture() })
            .simultaneousGesture(MagnifyGesture()
                .onChanged { value in if !inSeatView { model.scene.camera.zoomMap(by: value.magnification) } }
                .onEnded { _ in model.scene.camera.endGesture() })
        }
        .ignoresSafeArea()
        .background(Color(hex: 0x0B0C0E))
        .opacity(model.phase == .ready ? 1 : 0)
        .overlay {
            if model.phase == .ready, model.presentation == .plan, let map = model.map {
                SeatPlanView(model: model, map: map)
                    .transition(.opacity)
            }
        }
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
                        MapPanel(model: model, map: map)
                    }
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.smooth(duration: 0.4), value: model.mode)
        .animation(.easeInOut(duration: 0.45), value: model.presentation)
        .animation(.easeOut(duration: 0.6), value: model.phase)
        .navigationTitle("Sala \(model.showtime.room)")
        .navigationSubtitle("\(model.film.title) · \(model.showtime.format.rawValue) · \(model.showtime.dayLabel), \(model.showtime.time)")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar(inSeatView ? .hidden : .visible, for: .navigationBar)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Picker("Visualização", selection: Binding(get: { model.requestedPresentation }, set: { model.setPresentation($0) })) {
                    Image(systemName: "view.3d").accessibilityLabel("Sala em 3D").tag(SeatSelectionModel.Presentation.room)
                    Image(systemName: "square.grid.3x3").accessibilityLabel("Planta").tag(SeatSelectionModel.Presentation.plan)
                }
                .pickerStyle(.segmented)
                .frame(width: 104)
                .disabled(model.phase != .ready)
            }
        }
        .toolbar(.hidden, for: .tabBar)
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
