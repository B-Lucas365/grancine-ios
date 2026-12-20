import Foundation
import Observation

@MainActor
@Observable
final class SeatSelectionModel {
    enum Mode: Equatable { case map, seatView(String) }
    enum Phase: Equatable { case loading, ready, failed }
    enum Presentation: Hashable { case room, plan }

    let film: Film
    let showtime: Showtime
    let scene = TheaterScene()

    private(set) var phase: Phase = .loading
    private(set) var map: SeatMap?
    private(set) var mode: Mode = .map
    private(set) var presentation: Presentation = .room
    private var transition: Task<Void, Never>?
    private(set) var focused: String?
    private(set) var houseLightsOn = true
    private(set) var showsNumbers = false
    private(set) var isPanelExpanded = true
    private(set) var feedback = 0
    private(set) var rejection = 0

    init(film: Film, showtime: Showtime) {
        self.film = film
        self.showtime = showtime
    }

    var focusedSeat: TheaterLayout.Seat? { focused.flatMap { map?.layout.seat($0) } }

    func insight(for seat: TheaterLayout.Seat) -> SeatInsight? {
        map.map { SeatInsight(seat: seat, layout: $0.layout) }
    }

    func load() async {
        guard phase != .ready else { return }
        do {
            let layout = try TheaterLayout.bundled()
            map = SeatMap(layout: layout, sessionID: showtime.sessionID(for: film))
            try await scene.load(film: film, showtime: showtime)
            refresh()
            phase = .ready
            scene.camera.showMap(duration: 1.4)
            #if DEBUG
            applyDebugLaunch()
            #endif
        } catch {
            phase = .failed
        }
    }

    func tap(at point: CGPoint, in size: CGSize) {
        guard mode == .map, let map, let id = scene.seat(at: point, in: size, layout: map.layout) else { return }
        choose(id)
    }

    func choose(_ id: String) {
        guard let map else { return }
        guard map.state(of: id) != .occupied else {
            rejection += 1
            return
        }
        if map.toggle(id) {
            focused = map.selected.contains(id) ? id : map.selected.last
            feedback += 1
        } else {
            rejection += 1
        }
        refresh()
    }

    func remove(_ id: String) {
        guard let map, map.selected.contains(id) else { return }
        map.toggle(id)
        if focused == id { focused = map.selected.last }
        feedback += 1
        refresh()
    }

    func showSeatView(_ id: String) {
        guard let seat = map?.layout.seat(id) else { return }
        if presentation == .plan {
            transition?.cancel()
            presentation = .room
            scene.setCutawayVisible(true)
        }
        focused = id
        mode = .seatView(id)
        refresh()
        scene.camera.showSeat(seatViewPose(for: seat), duration: 1.4)
    }

    func step(_ offset: Int) {
        guard case .seatView(let id) = mode, let next = map?.layout.neighbor(of: id, offset: offset) else { return }
        focused = next.id
        mode = .seatView(next.id)
        feedback += 1
        refresh()
        scene.camera.showSeat(seatViewPose(for: next), duration: 0.45)
    }

    func confirmSeatView() {
        guard case .seatView(let id) = mode, let map, map.state(of: id) != .occupied else { return }
        map.select(id)
        feedback += 1
        showMap()
    }

    func showMap() {
        mode = .map
        refresh()
        scene.camera.showMap()
    }

    func setPresentation(_ target: Presentation) {
        guard presentation != target else { return }
        presentation = target
        feedback += 1
        transition?.cancel()
        if target == .plan {
            if mode != .map {
                mode = .map
                refresh()
            }
            scene.setCutawayVisible(false)
            scene.camera.showOverhead(duration: 1.0)
        } else {
            scene.camera.showMap(duration: 1.0)
            transition = Task {
                try? await Task.sleep(for: .milliseconds(450))
                guard !Task.isCancelled else { return }
                scene.setCutawayVisible(true)
            }
        }
    }

    func makeBooking() -> Booking? {
        guard let map, !map.selected.isEmpty else { return nil }
        let seats = map.selected.compactMap(map.layout.seat).map {
            Booking.Seat(id: $0.id, category: SeatCategory.of($0, in: map.layout))
        }
        return Booking(film: film, showtime: showtime, seats: seats)
    }

    func setPanelExpanded(_ expanded: Bool) {
        guard isPanelExpanded != expanded else { return }
        isPanelExpanded = expanded
        feedback += 1
    }

    func toggleNumbers() {
        guard let map else { return }
        showsNumbers.toggle()
        scene.setNumbersVisible(showsNumbers, layout: map.layout)
        feedback += 1
    }

    func toggleHouseLights() {
        houseLightsOn.toggle()
        scene.setHouseLights(on: houseLightsOn)
        feedback += 1
    }

    func canStep(_ offset: Int) -> Bool {
        guard case .seatView(let id) = mode else { return false }
        return map?.layout.neighbor(of: id, offset: offset) != nil
    }

    #if DEBUG
    private func applyDebugLaunch() {
        let args = CommandLine.arguments
        guard let i = args.firstIndex(of: "-seat"), args.indices.contains(i + 1), let map else { return }
        let id = ["F6", "F7", "F5", "F8", "G6", "G7"].first { map.state(of: $0) == .available } ?? "F6"
        map.select(id)
        focused = id
        refresh()
        if args[i + 1] == "view" { showSeatView(id) }
        if args[i + 1] == "plan" { setPresentation(.plan) }
        if args.contains("-numbers") { toggleNumbers() }
        if args.contains("-zoom") { scene.camera.stepOverheadZoom(2.2) }
        if args.contains("-collapsed") { setPanelExpanded(false) }
    }
    #endif

    private func seatViewPose(for seat: TheaterLayout.Seat) -> CameraRig.Pose {
        let screen = map?.layout.screen.center ?? [0, 4.5, -0.8]
        let eye = seat.position + [0, 1.2, 0.16]
        return CameraRig.Pose(eye: eye, target: [screen.x, eye.y - 2.4, screen.z], fieldOfView: 56)
    }

    private func refresh() {
        guard let map else { return }
        scene.refresh(map, focused: focused, seatView: mode != .map)
    }
}
