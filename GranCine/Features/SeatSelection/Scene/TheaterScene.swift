import RealityKit
import SwiftUI

@MainActor
final class TheaterScene {
    let root = Entity()
    let camera = CameraRig()

    private var seats: SeatInstances?
    private var roomModels: [ModelEntity] = []
    private var roomTexture: TextureResource?
    private var cutaway: Entity?
    private let focusHolder = Entity()
    private let focusSeat = ModelEntity()
    private let focusRing = ModelEntity()
    private let sightLine = ModelEntity()
    private let numbers = Entity()
    private var brightness: Float = 1
    private var natural = false

    func load(film: Film, showtime: Showtime) async throws {
        async let roomEntity = Entity(contentsOf: Self.resource("Room", "usdz"))
        async let seatEntity = Entity(contentsOf: Self.resource("Seat", "usdz"))
        async let roomTexture = Self.texture("room_bake")
        async let seatTexture = Self.texture("seat_bake")

        let room = try await roomEntity
        let texture = try await roomTexture
        self.roomTexture = texture
        cutaway = room.findEntity(named: "Cutaway")
        roomModels = Self.models(in: room.findEntity(named: "Room")) + Self.models(in: cutaway)
        applyRoomMaterial()
        if let screen = Self.models(in: room.findEntity(named: "Screen")).first {
            screen.model?.materials = [await marquee(film: film, showtime: showtime)]
        }
        root.addChild(room)

        let seatRoot = try await seatEntity
        guard let seatModel = Self.models(in: seatRoot).first, let seatMesh = seatModel.model?.mesh else {
            throw CocoaError(.fileReadCorruptFile)
        }
        let base = seatModel.transformMatrix(relativeTo: seatRoot)
        let instances = SeatInstances(mesh: seatMesh, texture: try await seatTexture, base: base)
        seats = instances
        root.addChild(instances.root)

        focusSeat.model = ModelComponent(mesh: seatMesh, materials: [instances.material(for: .selected, brightness: 1)])
        focusSeat.transform = Transform(matrix: base)
        focusHolder.addChild(focusSeat)
        focusHolder.isEnabled = false
        focusRing.model = ModelComponent(mesh: Self.ring(inner: 0.46, outer: 0.56), materials: [Self.glow(alpha: 0.9)])
        focusRing.isEnabled = false
        sightLine.model = ModelComponent(mesh: .generateBox(width: 0.03, height: 0.03, depth: 1), materials: [Self.glow(alpha: 0.55)])
        sightLine.isEnabled = false
        for entity in [focusHolder, focusRing, sightLine] { root.addChild(entity) }
        root.addChild(camera.entity)
    }

    func refresh(_ map: SeatMap, focused: String?, seatView: Bool) {
        seats?.update(map, excluding: focused)
        if natural != seatView {
            natural = seatView
            seats?.setAppearance(natural: natural, brightness: brightness)
        }
        guard let focused, let seat = map.layout.seat(focused), !seatView else {
            [focusHolder, focusRing, sightLine].forEach { $0.isEnabled = false }
            return
        }
        let state = map.state(of: focused)
        if let seats {
            focusSeat.model?.materials = [seats.material(for: state, brightness: brightness)]
        }
        focusHolder.isEnabled = true
        focusRing.isEnabled = true
        focusRing.position = seat.position + [0, 0.02, 0]
        pop(focusHolder, at: seat.position)

        let eye = seat.position + [0, 1.1, 0]
        let screen = map.layout.screen.center
        sightLine.isEnabled = true
        sightLine.transform = CameraRig.look(from: (eye + screen) / 2, at: screen)
        sightLine.scale = [1, 1, simd_distance(eye, screen)]
    }

    func setNumbersVisible(_ visible: Bool, layout: TheaterLayout) {
        if visible, numbers.children.isEmpty { buildNumbers(layout) }
        if numbers.parent == nil { root.addChild(numbers) }
        numbers.isEnabled = visible
    }

    private func buildNumbers(_ layout: TheaterLayout) {
        let material = UnlitMaterial(color: .white, applyPostProcessToneMap: false)
        let tilt = simd_quatf(angle: -.pi / 3, axis: [1, 0, 0])
        let gap: Float = 0.025
        var glyphs: [String: MeshResource] = [:]
        var placements: [String: [float4x4]] = [:]

        func glyph(_ text: String) -> MeshResource {
            if let mesh = glyphs[text] { return mesh }
            let mesh = MeshResource.generateText(
                text,
                extrusionDepth: 0.004,
                font: .systemFont(ofSize: 0.2, weight: .heavy),
                containerFrame: .zero,
                alignment: .left,
                lineBreakMode: .byClipping
            )
            glyphs[text] = mesh
            return mesh
        }

        for seat in layout.seats {
            let number = "\(seat.number)"
            let letterBounds = glyph(seat.row).bounds
            let numberBounds = glyph(number).bounds
            let width = letterBounds.extents.x + gap + numberBounds.extents.x
            let anchor = Transform(scale: .one, rotation: tilt, translation: seat.position + [0, 1.36, 0.36]).matrix
            let letterX = -width / 2 - letterBounds.min.x
            let numberX = -width / 2 + letterBounds.extents.x + gap - numberBounds.min.x
            placements[seat.row, default: []].append(anchor * Transform(translation: [letterX, -letterBounds.center.y, 0]).matrix)
            placements[number, default: []].append(anchor * Transform(translation: [numberX, -numberBounds.center.y, 0]).matrix)
        }

        for (text, transforms) in placements {
            guard let mesh = glyphs[text], let data = try? LowLevelInstanceData(instanceCount: transforms.count) else { continue }
            data.withMutableTransforms { buffer in
                for (index, transform) in transforms.enumerated() { buffer[index] = transform }
            }
            let entity = ModelEntity(mesh: mesh, materials: [material])
            if let instances = try? MeshInstancesComponent(mesh: mesh, instances: data) {
                entity.components.set(instances)
                numbers.addChild(entity)
            }
        }
    }

    func setCutawayVisible(_ visible: Bool) {
        cutaway?.isEnabled = visible
    }

    func setHouseLights(on: Bool) {
        brightness = on ? 1 : 0.38
        applyRoomMaterial()
        seats?.setAppearance(natural: natural, brightness: brightness)
    }

    func seat(at point: CGPoint, in size: CGSize, layout: TheaterLayout) -> String? {
        let ray = camera.ray(through: point, in: size)
        var best: (id: String, t: Float)?
        for seat in layout.seats {
            let low = seat.position + [-0.46, 0, -0.4]
            let high = seat.position + [0.46, 1.25, 0.44]
            if let t = Self.hit(ray.origin, ray.direction, low, high), t < (best?.t ?? .infinity) {
                best = (seat.id, t)
            }
        }
        return best?.id
    }

    private static func hit(_ origin: SIMD3<Float>, _ direction: SIMD3<Float>, _ low: SIMD3<Float>, _ high: SIMD3<Float>) -> Float? {
        let inverse = 1 / direction
        let a = (low - origin) * inverse
        let b = (high - origin) * inverse
        let near = simd_reduce_max(simd_min(a, b))
        let far = simd_reduce_min(simd_max(a, b))
        return far >= max(near, 0) ? near : nil
    }

    private func pop(_ entity: Entity, at position: SIMD3<Float>) {
        entity.transform = Transform(scale: [1.12, 1.12, 1.12], translation: position + [0, 0.12, 0])
        entity.move(to: Transform(translation: position), relativeTo: root, duration: 0.35, timingFunction: .easeOut)
    }

    private func applyRoomMaterial() {
        guard let roomTexture else { return }
        var material = UnlitMaterial(applyPostProcessToneMap: false)
        material.color = .init(tint: UIColor(white: CGFloat(brightness), alpha: 1), texture: .init(roomTexture))
        roomModels.forEach { $0.model?.materials = [material] }
    }

    private func marquee(film: Film, showtime: Showtime) async -> UnlitMaterial {
        var material = UnlitMaterial(applyPostProcessToneMap: false)
        let renderer = ImageRenderer(content: ScreenMarquee(film: film, showtime: showtime))
        renderer.scale = 1
        if let image = renderer.cgImage,
           let texture = try? await TextureResource(image: image, options: .init(semantic: .color, mipmapsMode: .allocateAndGenerateAll)) {
            material.color = .init(tint: .white, texture: .init(texture))
        }
        return material
    }

    private static func resource(_ name: String, _ ext: String) throws -> URL {
        guard let url = Bundle.main.url(forResource: name, withExtension: ext) else { throw CocoaError(.fileNoSuchFile) }
        return url
    }

    private static func texture(_ name: String) async throws -> TextureResource {
        try await TextureResource(contentsOf: resource(name, "jpg"), options: .init(semantic: .color, mipmapsMode: .allocateAndGenerateAll))
    }

    private static func models(in entity: Entity?) -> [ModelEntity] {
        guard let entity else { return [] }
        let own = (entity as? ModelEntity).map { [$0] } ?? []
        return own + entity.children.flatMap { models(in: $0) }
    }

    private static func glow(alpha: Float) -> UnlitMaterial {
        var material = UnlitMaterial(color: UIColor(red: 0.95, green: 0.64, blue: 0.23, alpha: 1), applyPostProcessToneMap: false)
        material.blending = .transparent(opacity: .init(floatLiteral: alpha))
        return material
    }

    private static func ring(inner: Float, outer: Float, segments: Int = 48) -> MeshResource {
        var positions: [SIMD3<Float>] = []
        var indices: [UInt32] = []
        for i in 0...segments {
            let a = Float(i) / Float(segments) * 2 * .pi
            positions.append([cos(a) * inner, 0, sin(a) * inner])
            positions.append([cos(a) * outer, 0, sin(a) * outer])
        }
        for i in 0..<segments {
            let b = UInt32(i * 2)
            indices += [b, b + 2, b + 1, b + 1, b + 2, b + 3]
        }
        var descriptor = MeshDescriptor(name: "ring")
        descriptor.positions = MeshBuffer(positions)
        descriptor.normals = MeshBuffer(Array(repeating: SIMD3<Float>(0, 1, 0), count: positions.count))
        descriptor.primitives = .triangles(indices)
        return (try? MeshResource.generate(from: [descriptor])) ?? .generatePlane(width: 1, depth: 1)
    }
}
