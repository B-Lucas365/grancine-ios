import RealityKit
import SwiftUI
import UIKit

@MainActor
@Observable
final class TheaterController {
    enum Mode: Equatable { case overview, pov(String) }
    enum SeatState { case available, occupied, selected }

    private(set) var mode: Mode = .overview
    private(set) var isReady = false

    @ObservationIgnored private let root = Entity()
    @ObservationIgnored private let camera = Entity()
    @ObservationIgnored private let iblEntity = Entity()
    @ObservationIgnored private var seats: [String: ModelEntity] = [:]
    @ObservationIgnored private var fabric: [SeatState: PhysicallyBasedMaterial] = [:]
    @ObservationIgnored private var shell = PhysicallyBasedMaterial()

    @ObservationIgnored private let target: SIMD3<Float> = [0, 1.6, 11.2]
    @ObservationIgnored private var yaw: Float = 0
    @ObservationIgnored private var pitch: Float = 0.72
    @ObservationIgnored private var distance: Float = 18
    @ObservationIgnored private var dragStart: (yaw: Float, pitch: Float)?
    @ObservationIgnored private var pinchStart: Float?

    private typealias L = TheaterLayout

    func build(film: Film, showtime: Showtime, occupied: Set<String>, selected: [String]) async -> Entity {
        var cam = PerspectiveCameraComponent(near: 0.05, far: 150, fieldOfViewInDegrees: 58)
        cam.fieldOfViewOrientation = .horizontal
        camera.components.set(cam)
        camera.transform = Self.look(from: [0, 30, 14], at: [0, 0, 11])
        root.addChild(camera)

        await buildEnvironment()
        buildRoom()
        await buildCurtains()
        await buildSeats(occupied: occupied, selected: Set(selected))
        await buildScreen(film: film, showtime: showtime)
        buildLights()
        applyIBL(to: root)
        return root
    }

    func start() {
        isReady = true
        go(to: .overview, duration: 2.2)
    }

    private func buildEnvironment() async {
        guard let image = Self.environmentImage(),
              let env = try? await EnvironmentResource(equirectangular: image) else { return }
        iblEntity.components.set(ImageBasedLightComponent(source: .single(env), intensityExponent: 2.3))
        root.addChild(iblEntity)
    }

    private func applyIBL(to entity: Entity) {
        if entity.components.has(ModelComponent.self) {
            entity.components.set(ImageBasedLightReceiverComponent(imageBasedLight: iblEntity))
        }
        entity.children.forEach(applyIBL)
    }

    private func buildRoom() {
        let W = L.halfWidth, A = L.aisleHalf, H = L.height
        var carpet = MeshBuilder(), walls = MeshBuilder(), panels = MeshBuilder(), trim = MeshBuilder(), leds = MeshBuilder(), ceiling = MeshBuilder()

        for i in 1..<L.rows.count {
            let h = Float(i) * L.rowRise, z = L.rowZ(i)
            for side: Float in [-1, 1] {
                let pw = W - A, px = side * (A + pw / 2)
                carpet.box([pw, h, L.rowDepth], at: [px, h / 2, z])
                trim.box([pw, 0.03, 0.04], at: [px, h + 0.012, z - L.rowDepth / 2 + 0.02])
                leds.box([pw - 0.3, 0.012, 0.02], at: [px, h - 0.05, z - L.rowDepth / 2 - 0.002])
            }
            let low = h - L.rowRise / 2
            carpet.box([A * 2, low, L.rowDepth / 2], at: [0, low / 2, z - L.rowDepth / 4])
            carpet.box([A * 2, h, L.rowDepth / 2], at: [0, h / 2, z + L.rowDepth / 4])
            leds.box([A * 2 - 0.2, 0.012, 0.02], at: [0, low - 0.04, z - L.rowDepth / 2 - 0.002])
            leds.box([A * 2 - 0.2, 0.012, 0.02], at: [0, h - 0.04, z - 0.002])
        }
        let lastH = Float(L.rows.count - 1) * L.rowRise
        let backDepth = L.back - (L.rowZ(L.rows.count - 1) + L.rowDepth / 2)
        carpet.box([W * 2, lastH, backDepth], at: [0, lastH / 2, L.back - backDepth / 2])

        let floorDepth = L.firstRowZ - L.front + L.rowDepth
        carpet.quad(at: [0, 0, (L.front + L.firstRowZ) / 2], u: [W, 0, 0], v: [0, 0, -floorDepth / 2])
        carpet.box([W * 2 - 1, 0.45, 1.6], at: [0, 0.225, L.front + 0.8])
        leds.box([W * 2 - 1.2, 0.012, 0.02], at: [0, 0.4, L.front + 1.61])

        let length = L.back - L.front, midZ = (L.back + L.front) / 2
        walls.quad(at: [-W, H / 2, midZ], u: [0, 0, -length / 2], v: [0, H / 2, 0])
        walls.quad(at: [W, H / 2, midZ], u: [0, 0, length / 2], v: [0, H / 2, 0])
        walls.quad(at: [0, H / 2, L.front], u: [W, 0, 0], v: [0, H / 2, 0])
        walls.quad(at: [0, H / 2, L.back], u: [-W, 0, 0], v: [0, H / 2, 0])
        ceiling.quad(at: [0, H, midZ], u: [W, 0, 0], v: [0, 0, length / 2])

        var z = L.front + 2.4
        while z + 1.9 < L.back {
            let base = L.floorAt(z + 0.95) + 0.9
            let top = H - 1.2
            for side: Float in [-1, 1] {
                panels.box([0.08, top - base, 1.84], at: [side * (W - 0.04), (base + top) / 2, z + 0.95])
                leds.box([0.02, top - base, 0.025], at: [side * (W - 0.012), (base + top) / 2, z + 1.94])
            }
            z += 2.0
        }

        trim.box([L.screen.width + 0.5, L.screen.height + 0.5, 0.08], at: [0, L.screen.y, L.screen.z - 0.05])

        add(carpet, Self.pbr(0x1E1618, roughness: 0.98))
        add(walls, Self.pbr(0x161112, roughness: 0.95))
        add(ceiling, Self.pbr(0x0C0A0A, roughness: 1))
        var panelMat = Self.pbr(0x3A2A28, roughness: 0.9)
        panelMat.sheen = .init(tint: UIColor(white: 0.18, alpha: 1))
        add(panels, panelMat)
        var lacquer = Self.pbr(0x0E0C0C, roughness: 0.3, metallic: 0.1)
        lacquer.clearcoat = .init(floatLiteral: 0.8)
        add(trim, lacquer)
        add(leds, UnlitMaterial(color: UIColor(hex: 0xFFB36B)))
    }

    private func buildCurtains() async {
        let fold = MeshResource.generateCylinder(height: L.height - 0.4, radius: 0.13)
        var transforms: [Transform] = []
        for side: Float in [-1, 1] {
            var x: Float = L.screen.width / 2 + 0.45
            while x < L.halfWidth - 0.1 {
                transforms.append(Transform(translation: [side * x, (L.height - 0.4) / 2, L.front + 0.25 + Float(transforms.count % 2) * 0.08]))
                x += 0.19
            }
        }
        guard let mesh = try? await Self.composite([("fold", fold, 0, transforms)]) else { return }
        var velvet = Self.pbr(0x4A0E14, roughness: 0.85)
        velvet.sheen = .init(tint: UIColor(hex: 0x9A4A50))
        root.addChild(ModelEntity(mesh: mesh, materials: [velvet]))
    }

    private func buildSeats(occupied: Set<String>, selected: Set<String>) async {
        let tilt = simd_quatf(angle: -0.16, axis: [1, 0, 0])
        let cushion = MeshResource.generateBox(width: 0.6, height: 0.17, depth: 0.56, cornerRadius: 0.07)
        let back = MeshResource.generateBox(width: 0.6, height: 0.74, depth: 0.16, cornerRadius: 0.07)
        let arm = MeshResource.generateBox(width: 0.1, height: 0.07, depth: 0.62, cornerRadius: 0.03)
        let side = MeshResource.generateBox(width: 0.06, height: 0.6, depth: 0.56, cornerRadius: 0.02)
        let backShell = MeshResource.generateBox(width: 0.68, height: 0.82, depth: 0.05, cornerRadius: 0.025)
        let parts: [(String, MeshResource, Int, [Transform])] = [
            ("cushion", cushion, 0, [Transform(translation: [0, 0.47, -0.03])]),
            ("back", back, 0, [Transform(rotation: tilt, translation: [0, 0.94, 0.26])]),
            ("arm", arm, 1, [Transform(translation: [-0.37, 0.68, 0.02]), Transform(translation: [0.37, 0.68, 0.02])]),
            ("side", side, 1, [Transform(translation: [-0.37, 0.32, 0.04]), Transform(translation: [0.37, 0.32, 0.04])]),
            ("shell", backShell, 0, [Transform(rotation: tilt, translation: [0, 0.92, 0.36])]),
        ]
        guard let mesh = try? await Self.composite(parts) else { return }

        var available = Self.pbr(0x8A1622, roughness: 0.82)
        available.sheen = .init(tint: UIColor(hex: 0xB86A72))
        var taken = Self.pbr(0x2C2729, roughness: 0.9)
        taken.sheen = .init(tint: UIColor(white: 0.12, alpha: 1))
        var mine = Self.pbr(0xF2A33A, roughness: 0.6)
        mine.sheen = .init(tint: UIColor(hex: 0xFFE0B0))
        mine.emissiveColor = .init(color: UIColor(hex: 0xF2A33A))
        mine.emissiveIntensity = 0.55
        fabric = [.available: available, .occupied: taken, .selected: mine]
        shell = Self.pbr(0x141112, roughness: 0.32, metallic: 0.05)
        shell.clearcoat = .init(floatLiteral: 0.7)
        shell.clearcoatRoughness = .init(floatLiteral: 0.15)

        let hitShape = ShapeResource.generateBox(size: [0.9, 1.25, 0.85]).offsetBy(translation: [0, 0.62, 0.05])
        for seat in L.seats {
            let state: SeatState = occupied.contains(seat.id) ? .occupied : selected.contains(seat.id) ? .selected : .available
            let e = ModelEntity(mesh: mesh, materials: [fabric[state]!, shell])
            e.name = seat.id
            e.position = seat.position + (state == .selected ? [0, 0.05, 0] : .zero)
            if state != .occupied {
                e.components.set(CollisionComponent(shapes: [hitShape]))
                e.components.set(InputTargetComponent())
                e.components.set(HoverEffectComponent())
            }
            seats[seat.id] = e
            root.addChild(e)
        }
    }

    private func buildScreen(film: Film, showtime: Showtime) async {
        let renderer = ImageRenderer(content: ScreenMarquee(film: film, showtime: showtime).frame(width: 2048, height: 857))
        renderer.scale = 1
        var material = UnlitMaterial(color: UIColor(hex: 0x1A1410))
        if let cg = renderer.cgImage, let tex = try? await TextureResource(image: cg, options: .init(semantic: .color, mipmapsMode: .allocateAndGenerateAll)) {
            material.color = .init(tint: .white, texture: .init(tex))
        }
        let screen = ModelEntity(mesh: .generatePlane(width: L.screen.width, height: L.screen.height), materials: [material])
        screen.position = [0, L.screen.y, L.screen.z]
        root.addChild(screen)
    }

    private func buildLights() {
        let projector = Entity()
        projector.components.set(SpotLightComponent(color: UIColor(hex: 0xFFE6CC), intensity: 900_000, innerAngleInDegrees: 40, outerAngleInDegrees: 85, attenuationRadius: 40))
        projector.transform = Self.look(from: [0, L.screen.y, L.screen.z + 0.6], at: [0, 1.5, 14])
        root.addChild(projector)

        let key = Entity()
        key.components.set(DirectionalLightComponent(color: UIColor(hex: 0xFFE2C4), intensity: 2400))
        key.components.set(DirectionalLightComponent.Shadow(maximumDistance: 40, depthBias: 2))
        key.transform = Self.look(from: [3, 14, -2], at: [0, 0, 12])
        root.addChild(key)

        for (x, z) in [(Float(-4.2), Float(9.5)), (4.2, 9.5), (-4.2, 16), (4.2, 16), (0, 3)] {
            let light = Entity()
            light.components.set(SpotLightComponent(color: UIColor(hex: 0xFFC890), intensity: 220_000, innerAngleInDegrees: 18, outerAngleInDegrees: 48, attenuationRadius: 16))
            light.transform = Self.look(from: [x, L.height - 0.1, z], at: [x, 0, z + 0.3])
            root.addChild(light)
        }
    }

    func setSeat(_ id: String, selected: Bool) {
        guard let e = seats[id], let seat = L.seatByID[id] else { return }
        e.model?.materials = [fabric[selected ? .selected : .available]!, shell]
        var lifted = e.transform
        lifted.translation = seat.position + (selected ? [0, 0.12, 0] : .zero)
        lifted.scale = selected ? [1.08, 1.08, 1.08] : .one
        e.move(to: lifted, relativeTo: root, duration: 0.16, timingFunction: .easeOut)
        Task {
            try? await Task.sleep(for: .milliseconds(170))
            var rest = lifted
            rest.translation = seat.position + (selected ? [0, 0.05, 0] : .zero)
            rest.scale = .one
            e.move(to: rest, relativeTo: root, duration: 0.32, timingFunction: .easeInOut)
        }
    }

    func go(to mode: Mode, duration: TimeInterval = 1.2) {
        self.mode = mode
        let transform: Transform
        switch mode {
        case .overview:
            transform = orbitTransform()
        case .pov(let id):
            guard let p = L.seatByID[id]?.position else { return }
            transform = Self.look(from: p + [0, 1.15, 0.1], at: L.screenCenter)
        }
        camera.move(to: transform, relativeTo: root, duration: UIAccessibility.isReduceMotionEnabled ? 0 : duration, timingFunction: .easeInOut)
    }

    func orbit(translation: CGSize) {
        guard mode == .overview else { return }
        let start = dragStart ?? (yaw, pitch)
        dragStart = start
        yaw = max(-0.75, min(0.75, start.yaw - Float(translation.width) / 380))
        pitch = max(0.18, min(1.15, start.pitch + Float(translation.height) / 480))
        camera.transform = orbitTransform()
    }

    func zoom(scale: CGFloat) {
        guard mode == .overview else { return }
        let start = pinchStart ?? distance
        pinchStart = start
        distance = max(10, min(28, start / Float(scale)))
        camera.transform = orbitTransform()
    }

    func endGestures() {
        dragStart = nil
        pinchStart = nil
    }

    private func orbitTransform() -> Transform {
        let offset = SIMD3<Float>(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * distance
        return Self.look(from: target + offset, at: target)
    }

    private func add(_ builder: MeshBuilder, _ material: some RealityKit.Material) {
        guard !builder.isEmpty, let mesh = try? builder.mesh(named: "m") else { return }
        root.addChild(ModelEntity(mesh: mesh, materials: [material]))
    }

    static func look(from eye: SIMD3<Float>, at target: SIMD3<Float>) -> Transform {
        let z = -simd_normalize(target - eye)
        let x = simd_normalize(simd_cross([0, 1, 0], z))
        let y = simd_cross(z, x)
        return Transform(scale: .one, rotation: simd_quatf(simd_float3x3(columns: (x, y, z))), translation: eye)
    }

    static func pbr(_ hex: UInt32, roughness: Float, metallic: Float = 0) -> PhysicallyBasedMaterial {
        var m = PhysicallyBasedMaterial()
        m.baseColor = .init(tint: UIColor(hex: hex))
        m.roughness = .init(floatLiteral: roughness)
        m.metallic = .init(floatLiteral: metallic)
        return m
    }

    static func composite(_ parts: [(String, MeshResource, Int, [Transform])]) async throws -> MeshResource {
        var models: [MeshResource.Model] = []
        var instances: [MeshResource.Instance] = []
        for (id, mesh, material, transforms) in parts {
            guard var model = mesh.contents.models.first else { continue }
            model.id = id
            model.parts = MeshPartCollection(model.parts.map { part in
                var p = part
                p.materialIndex = material
                return p
            })
            models.append(model)
            for (i, t) in transforms.enumerated() {
                instances.append(.init(id: "\(id)-\(i)", model: id, at: t.matrix))
            }
        }
        var contents = MeshResource.Contents()
        contents.models = MeshModelCollection(models)
        contents.instances = MeshInstanceCollection(instances)
        return try MeshResource.generate(from: contents)
    }

    static func environmentImage() -> CGImage? {
        let w = 512, h = 256
        guard let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        let colors = [
            UIColor(red: 0.30, green: 0.22, blue: 0.17, alpha: 1).cgColor,
            UIColor(red: 0.16, green: 0.11, blue: 0.09, alpha: 1).cgColor,
            UIColor(red: 0.05, green: 0.04, blue: 0.04, alpha: 1).cgColor,
        ] as CFArray
        let gradient = CGGradient(colorsSpace: nil, colors: colors, locations: [0, 0.5, 1])!
        ctx.drawLinearGradient(gradient, start: CGPoint(x: 0, y: h), end: CGPoint(x: 0, y: 0), options: [])
        ctx.setFillColor(UIColor(red: 1, green: 0.9, blue: 0.78, alpha: 1).cgColor)
        for i in 0..<8 {
            ctx.fillEllipse(in: CGRect(x: CGFloat(i) * 64 + 20, y: CGFloat(h) - 30, width: 22, height: 10))
        }
        return ctx.makeImage()
    }
}

struct ScreenMarquee: View {
    let film: Film
    let showtime: Showtime

    var body: some View {
        ZStack {
            RadialGradient(colors: [Color(hex: 0x3A2616), Color(hex: 0x120D0A)], center: .center, startRadius: 0, endRadius: 1100)
            VStack(spacing: 28) {
                Label("GranCine", systemImage: "film")
                    .font(.system(size: 64, weight: .semibold))
                    .foregroundStyle(Color(hex: 0xF2A33A))
                Text(film.title)
                    .font(.system(size: 150, weight: .bold))
                    .fontWidth(.condensed)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.4)
                Text("\(showtime.dayLabel) · \(showtime.time) · Sala \(showtime.room)")
                    .font(.system(size: 52, weight: .medium))
                    .foregroundStyle(.white.opacity(0.6))
            }
            .padding(120)
        }
    }
}
