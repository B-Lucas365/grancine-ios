import RealityKit
import SwiftUI
import UIKit

@MainActor
@Observable
final class TheaterController {
    enum Mode: Equatable { case intro, overview, seat(String), pov(String) }

    private(set) var mode: Mode = .intro
    private(set) var isReady = false

    @ObservationIgnored private let root = Entity()
    @ObservationIgnored private let camera = Entity()
    @ObservationIgnored private var seatEntities: [String: ModelEntity] = [:]
    @ObservationIgnored private var materials: [SeatState: RealityKit.Material] = [:]
    @ObservationIgnored private var screenEntity: ModelEntity?

    @ObservationIgnored private let target: SIMD3<Float> = [0, 2.6, 10.5]
    @ObservationIgnored private var yaw: Float = 0
    @ObservationIgnored private var pitch: Float = 0.62
    @ObservationIgnored private var distance: Float = 20
    @ObservationIgnored private var dragStart: (yaw: Float, pitch: Float)?
    @ObservationIgnored private var pinchStart: Float?

    enum SeatState { case available, occupied, selected }


    func build(film: Film, showtime: Showtime, occupied: Set<String>, selected: [String]) async -> Entity {
        var cam = PerspectiveCameraComponent(near: 0.05, far: 120, fieldOfViewInDegrees: 62)
        cam.fieldOfViewOrientation = .horizontal
        camera.components.set(cam)
        camera.transform = Self.look(from: [0, 34, 13], at: [0, 0, 12.6])
        root.addChild(camera)

        buildRoom()
        buildSeats(occupied: occupied, selected: Set(selected))
        buildLights()
        await buildScreen(film: film, showtime: showtime)

        return root
    }

    func start() {
        isReady = true
        go(to: .overview, duration: 1.8)
    }

    private func buildRoom() {
        typealias L = TheaterLayout
        let W = L.halfWidth, A = L.aisleHalf
        var steps = MeshBuilder(), leds = MeshBuilder(), structure = MeshBuilder(), shell = MeshBuilder()

        for i in 1..<L.rows.count {
            let h = Float(i) * L.rowRise, z = L.rowZ(i)
            for side: Float in [-1, 1] {
                let pw = W - A, px = side * (A + pw / 2)
                steps.box([pw, h, L.rowDepth], at: [px, h / 2, z])
                leds.box([pw - 0.2, 0.018, 0.03], at: [px, h + 0.002, z - L.rowDepth / 2 + 0.02])
            }
            let low = h - L.rowRise / 2
            steps.box([A * 2, low, L.rowDepth / 2], at: [0, low / 2, z - L.rowDepth / 4])
            steps.box([A * 2, h, L.rowDepth / 2], at: [0, h / 2, z + L.rowDepth / 4])
            leds.box([A * 2 - 0.1, 0.018, 0.03], at: [0, low + 0.002, z - L.rowDepth / 2 + 0.02])
            leds.box([A * 2 - 0.1, 0.018, 0.03], at: [0, h + 0.002, z + 0.02])
        }
        let lastH = Float(L.rows.count - 1) * L.rowRise
        let backDepth = L.back - (L.rowZ(L.rows.count - 1) + L.rowDepth / 2)
        steps.box([W * 2, lastH, backDepth], at: [0, lastH / 2, L.back - backDepth / 2])

        let z0 = L.firstRowZ - L.rowDepth / 2, z1 = L.rowZ(L.rows.count - 1) + L.rowDepth / 2
        let len = hypot(z1 - z0, lastH), angle = atan2(lastH, z1 - z0)
        for side: Float in [-1, 1] {
            structure.box([0.06, 0.06, len], at: [side * (W - 0.12), 1.0 + lastH / 2, (z0 + z1) / 2], rotationX: -angle)
            leds.box([0.03, 0.012, len], at: [side * (W - 0.12), 0.965 + lastH / 2, (z0 + z1) / 2], rotationX: -angle)
        }
        var z = L.front + 1.6
        while z < L.back {
            for side: Float in [-1, 1] { structure.box([0.22, L.height, 0.14], at: [side * (W - 0.11), L.height / 2, z + 1.6]) }
            z += 2
        }
        var sconces = MeshBuilder()
        for sz: Float in [1.6, 5.4, 9.4, 13.4, 17.4] {
            for side: Float in [-1, 1] {
                let y = L.floorAt(sz) + 3.6
                structure.box([0.08, 0.36, 0.16], at: [side * (W - 0.04), y, sz])
                sconces.box([0.02, 0.9, 0.3], at: [side * (W - 0.1), y + 0.5, sz])
            }
        }
        structure.box([L.screen.width + 0.6, L.screen.height + 0.6, 0.1], at: [0, L.screen.y, L.screen.z - 0.06])

        let length = L.back - L.front, midZ = (L.back + L.front) / 2
        let H = L.height, floorDepth = L.firstRowZ - L.front + L.rowDepth
        shell.quad(at: [0, 0, (L.front + L.firstRowZ) / 2], u: [W, 0, 0], v: [0, 0, -floorDepth / 2])
        shell.quad(at: [-W, H / 2, midZ], u: [0, 0, -length / 2], v: [0, H / 2, 0])
        shell.quad(at: [W, H / 2, midZ], u: [0, 0, length / 2], v: [0, H / 2, 0])
        shell.quad(at: [0, H, midZ], u: [W, 0, 0], v: [0, 0, length / 2])
        shell.quad(at: [0, H / 2, L.front], u: [W, 0, 0], v: [0, H / 2, 0])
        shell.quad(at: [0, H / 2, L.back], u: [-W, 0, 0], v: [0, H / 2, 0])

        add(steps, "steps", Self.pbr(0x201A1C, roughness: 0.92))
        add(shell, "shell", Self.pbr(0x241E1F, roughness: 0.9))
        add(structure, "structure", Self.pbr(0x1A1516, roughness: 0.6, metallic: 0.2))
        add(leds, "leds", UnlitMaterial(color: UIColor(hex: 0xFFB36B)))
        var glow = UnlitMaterial(color: UIColor(hex: 0xFFC58A).withAlphaComponent(0.35))
        glow.blending = .transparent(opacity: 0.35)
        add(sconces, "sconces", glow)

        let booth = ModelEntity(mesh: .generatePlane(width: 0.9, height: 0.5), materials: [UnlitMaterial(color: UIColor(hex: 0xFFF2DC))])
        booth.position = [0, L.height - 1.6, L.back - 0.02]
        booth.orientation = simd_quatf(angle: .pi, axis: [0, 1, 0])
        root.addChild(booth)
    }

    private func add(_ builder: MeshBuilder, _ name: String, _ material: some RealityKit.Material) {
        guard !builder.isEmpty, let mesh = try? builder.mesh(named: name) else { return }
        root.addChild(ModelEntity(mesh: mesh, materials: [material]))
    }

    private func buildSeats(occupied: Set<String>, selected: Set<String>) {
        var b = MeshBuilder()
        b.box([0.78, 0.16, 0.58], at: [0, 0.44, -0.02])
        b.box([0.78, 0.78, 0.14], at: [0, 0.86, 0.28], rotationX: -0.12)
        b.box([0.78, 0.36, 0.5], at: [0, 0.18, 0.02])
        for side: Float in [-1, 1] { b.box([0.08, 0.26, 0.6], at: [side * 0.43, 0.6, 0.02]) }
        guard let mesh = try? b.mesh(named: "seat") else { return }

        materials[.available] = Self.pbr(0x8E1C26, roughness: 0.75)
        materials[.occupied] = Self.pbr(0x3A3335, roughness: 0.9)
        var sel = Self.pbr(0xF2A33A, roughness: 0.5)
        sel.emissiveColor = .init(color: UIColor(hex: 0xF2A33A))
        sel.emissiveIntensity = 0.9
        materials[.selected] = sel

        let shape = ShapeResource.generateBox(size: [0.9, 1.2, 0.8]).offsetBy(translation: [0, 0.6, 0])
        for seat in TheaterLayout.seats {
            let state: SeatState = occupied.contains(seat.id) ? .occupied : selected.contains(seat.id) ? .selected : .available
            let e = ModelEntity(mesh: mesh, materials: [materials[state]!])
            e.name = seat.id
            e.position = seat.position + (state == .selected ? [0, 0.06, 0] : .zero)
            if state != .occupied {
                e.components.set(CollisionComponent(shapes: [shape]))
                e.components.set(InputTargetComponent())
            }
            seatEntities[seat.id] = e
            root.addChild(e)
        }
    }

    private func buildLights() {
        let screenLight = Entity()
        screenLight.components.set(PointLightComponent(color: UIColor(hex: 0xFFF1DE), intensity: 90_000, attenuationRadius: 30))
        screenLight.position = [0, 4.5, 3]
        root.addChild(screenLight)

        for (x, z) in [(Float(-4), Float(9)), (4, 9), (-4, 16), (4, 16)] {
            let spot = Entity()
            spot.components.set(SpotLightComponent(color: UIColor(hex: 0xFFC58A), intensity: 40_000, innerAngleInDegrees: 30, outerAngleInDegrees: 70, attenuationRadius: 18))
            spot.transform = Self.look(from: [x, 10.5, z], at: [x, 0, z + 0.5])
            root.addChild(spot)
        }
    }

    private func buildScreen(film: Film, showtime: Showtime) async {
        let renderer = ImageRenderer(content: ScreenMarquee(film: film, showtime: showtime).frame(width: 1560, height: 653))
        renderer.scale = 1
        var material = UnlitMaterial(color: UIColor(hex: 0xEDE6DA))
        if let cg = renderer.cgImage, let tex = try? await TextureResource(image: cg, options: .init(semantic: .color)) {
            material.color = .init(tint: .white, texture: .init(tex))
        }
        let L = TheaterLayout.self
        let screen = ModelEntity(mesh: .generatePlane(width: L.screen.width, height: L.screen.height), materials: [material])
        screen.position = [0, L.screen.y, L.screen.z]
        screenEntity = screen
        root.addChild(screen)
    }


    func setSeat(_ id: String, selected: Bool) {
        guard let e = seatEntities[id], let seat = TheaterLayout.seatByID[id] else { return }
        e.model?.materials = [materials[selected ? .selected : .available]!]
        var t = e.transform
        t.translation = seat.position + (selected ? [0, 0.06, 0] : .zero)
        t.scale = selected ? [1.04, 1.04, 1.04] : .one
        e.move(to: t, relativeTo: root, duration: 0.28, timingFunction: .easeOut)
    }


    func go(to mode: Mode, duration: TimeInterval = 1.1) {
        self.mode = mode
        let transform: Transform
        switch mode {
        case .intro:
            transform = Self.look(from: [0, 34, 13], at: [0, 0, 12.6])
        case .overview:
            transform = orbitTransform()
        case .seat(let id):
            guard let p = TheaterLayout.seatByID[id]?.position else { return }
            transform = Self.look(from: p + [1.5, 1.7, -2.3], at: p + [0, 0.55, 0])
        case .pov(let id):
            guard let p = TheaterLayout.seatByID[id]?.position else { return }
            transform = Self.look(from: p + [0, 1.18, 0.18], at: TheaterLayout.screenCenter)
        }
        let reduceMotion = UIAccessibility.isReduceMotionEnabled
        camera.move(to: transform, relativeTo: root, duration: reduceMotion ? 0 : duration, timingFunction: .easeInOut)
    }

    func orbit(translation: CGSize) {
        guard mode == .overview else { return }
        let start = dragStart ?? (yaw, pitch)
        dragStart = start
        yaw = max(-0.7, min(0.7, start.yaw - Float(translation.width) / 400))
        pitch = max(0.12, min(1.1, start.pitch + Float(translation.height) / 500))
        camera.transform = orbitTransform()
    }

    func zoom(scale: CGFloat) {
        guard mode == .overview else { return }
        let start = pinchStart ?? distance
        pinchStart = start
        distance = max(12, min(32, start / Float(scale)))
        camera.transform = orbitTransform()
    }

    func endGestures() { dragStart = nil; pinchStart = nil }

    private func orbitTransform() -> Transform {
        let offset = SIMD3<Float>(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * distance
        return Self.look(from: target + offset, at: target)
    }


    static func look(from eye: SIMD3<Float>, at target: SIMD3<Float>) -> Transform {
        let f = simd_normalize(target - eye)
        let z = -f
        let x = simd_normalize(simd_cross([0, 1, 0], z))
        let y = simd_cross(z, x)
        let rotation = simd_quatf(simd_float3x3(columns: (x, y, z)))
        return Transform(scale: .one, rotation: rotation, translation: eye)
    }

    static func pbr(_ hex: UInt32, roughness: Float, metallic: Float = 0) -> PhysicallyBasedMaterial {
        var m = PhysicallyBasedMaterial()
        m.baseColor = .init(tint: UIColor(hex: hex))
        m.roughness = .init(floatLiteral: roughness)
        m.metallic = .init(floatLiteral: metallic)
        return m
    }
}

struct ScreenMarquee: View {
    let film: Film
    let showtime: Showtime

    var body: some View {
        ZStack {
            RadialGradient(colors: [Color(hex: 0xFFF8EC), Color(hex: 0xE9DFCF)], center: .center, startRadius: 0, endRadius: 900)
            VStack(spacing: 22) {
                Text("GranCine")
                    .font(.system(size: 120, weight: .heavy))
                    .foregroundStyle(Color(hex: 0xC97A16))
                Text(film.title)
                    .font(.system(size: 64, weight: .bold))
                    .foregroundStyle(Color(hex: 0x2A2220))
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                Text("Sessão \(showtime.time) · Sala \(showtime.room) · \(showtime.format)")
                    .font(.system(size: 34, weight: .medium))
                    .foregroundStyle(Color(hex: 0x6E625A))
            }
            .padding(80)
        }
    }
}
