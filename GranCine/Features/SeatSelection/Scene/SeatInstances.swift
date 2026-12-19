import RealityKit
import UIKit

@MainActor
final class SeatInstances {
    let root = Entity()
    private let mesh: MeshResource
    private let texture: TextureResource
    private let base: float4x4
    private var groups: [SeatMap.State: ModelEntity] = [:]
    private let bounds = BoundingBox(min: [-9, -1, -2], max: [9, 6, 23])

    static let fabric = UIColor(red: 0.40, green: 0.44, blue: 0.56, alpha: 1)

    static let palette: [SeatMap.State: UIColor] = [
        .available: UIColor(red: 0.74, green: 0.77, blue: 0.84, alpha: 1),
        .occupied: UIColor(red: 0.2, green: 0.21, blue: 0.24, alpha: 1),
        .selected: UIColor(red: 0.95, green: 0.64, blue: 0.23, alpha: 1),
    ]

    init(mesh: MeshResource, texture: TextureResource, base: float4x4) {
        self.mesh = mesh
        self.texture = texture
        self.base = base
        for state in [SeatMap.State.available, .occupied, .selected] {
            let entity = ModelEntity(mesh: mesh, materials: [material(for: state, brightness: 1)])
            groups[state] = entity
            root.addChild(entity)
        }
    }

    func material(for state: SeatMap.State, brightness: Float, natural: Bool = false) -> UnlitMaterial {
        var material = UnlitMaterial(applyPostProcessToneMap: false)
        let tint = (natural ? Self.fabric : Self.palette[state]!).scaled(by: CGFloat(brightness))
        material.color = .init(tint: tint, texture: .init(texture))
        return material
    }

    func update(_ map: SeatMap, excluding hidden: String?) {
        for (state, entity) in groups {
            let seats = map.layout.seats.filter { $0.id != hidden && map.state(of: $0.id) == state }
            guard !seats.isEmpty, let data = try? LowLevelInstanceData(instanceCount: seats.count) else {
                entity.isEnabled = false
                continue
            }
            data.withMutableTransforms { transforms in
                for (index, seat) in seats.enumerated() {
                    transforms[index] = Transform(translation: seat.position).matrix * base
                }
            }
            if let component = try? MeshInstancesComponent(mesh: mesh, instances: data) {
                entity.components.set(component)
                entity.isEnabled = true
            }
        }
    }

    func setAppearance(natural: Bool, brightness: Float) {
        for (state, entity) in groups {
            entity.model?.materials = [material(for: state, brightness: brightness, natural: natural)]
        }
    }
}

extension UIColor {
    func scaled(by factor: CGFloat) -> UIColor {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        getRed(&r, green: &g, blue: &b, alpha: &a)
        return UIColor(red: r * factor, green: g * factor, blue: b * factor, alpha: a)
    }
}
