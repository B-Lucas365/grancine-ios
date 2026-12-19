import Foundation
import Observation

@MainActor
@Observable
final class SeatSelectionModel {
    enum Mode: Equatable { case map, seatView(String) }
    enum Phase: Equatable { case loading, ready, failed }

    let film: Film
    let showtime: Showtime
    let scene = TheaterScene()

    private(set) var phase: Phase = .loading
    private(set) var map: SeatMap?
    private(set) var mode: Mode = .map
    private(set) var focused: String?
    private(set) var houseLightsOn = true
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
            scene.setCutawayVisible(false)
            scene.camera.showMap(duration: 1.6)
            #if DEBUG
            applyDebugLaunch()
            #endif
        } catch {
            phase = .failed
        }
    }

    func tap(at point: CGPoint, in size: CGSize) {
        guard mode == .map, let map, let id = scene.seat(at: point, in: size, layout: map.layout) else { return }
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
        focused = id
        mode = .seatView(id)
        scene.setCutawayVisible(true)
        refresh()
        scene.camera.move(to: seatViewPose(for: seat), duration: 1.4)
    }

    func step(_ offset: Int) {
        guard case .seatView(let id) = mode, let next = map?.layout.neighbor(of: id, offset: offset) else { return }
        focused = next.id
        mode = .seatView(next.id)
        feedback += 1
        refresh()
        scene.camera.move(to: seatViewPose(for: next), duration: 0.45)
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
        Task {
            try? await Task.sleep(for: .milliseconds(350))
            if mode == .map { scene.setCutawayVisible(false) }
        }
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
        let id = map.layout.seats.map(\.id).first { $0.hasPrefix("F") && map.state(of: $0) == .available } ?? "F6"
        map.select(id)
        focused = id
        refresh()
        if args[i + 1] == "view" { showSeatView(id) }
    }
    #endif

    private func seatViewPose(for seat: TheaterLayout.Seat) -> CameraRig.Pose {
        let screen = map?.layout.screen.center ?? [0, 4.5, -0.8]
        return CameraRig.Pose(eye: seat.position + [0, 1.12, 0.12], target: [screen.x * 0.5, screen.y - 2.4, screen.z], fieldOfView: 72)
    }

    private func refresh() {
        guard let map else { return }
        scene.refresh(map, focused: focused, showsSightLine: mode == .map)
    }
}
