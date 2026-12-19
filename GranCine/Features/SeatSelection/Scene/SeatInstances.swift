import RealityKit
import UIKit

@MainActor
final class SeatInstances {
    let root = Entity()
    private let mesh: MeshResource
    private let texture: TextureResource
    private var groups: [SeatMap.State: ModelEntity] = [:]
    private let bounds = BoundingBox(min: [-9, -1, -2], max: [9, 6, 23])

    static let palette: [SeatMap.State: UIColor] = [
        .available: UIColor(red: 0.36, green: 0.78, blue: 0.5, alpha: 1),
        .occupied: UIColor(white: 0.34, alpha: 1),
        .selected: UIColor(red: 0.95, green: 0.64, blue: 0.23, alpha: 1),
    ]

    init(mesh: MeshResource, texture: TextureResource) {
        self.mesh = mesh
        self.texture = texture
        for state in [SeatMap.State.available, .occupied, .selected] {
            let entity = ModelEntity(mesh: mesh, materials: [material(for: state, brightness: 1)])
            groups[state] = entity
            root.addChild(entity)
        }
    }

    func material(for state: SeatMap.State, brightness: Float) -> UnlitMaterial {
        var material = UnlitMaterial(applyPostProcessToneMap: false)
        let tint = Self.palette[state]!.scaled(by: CGFloat(brightness))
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
                    transforms[index] = Transform(translation: seat.position).matrix
                }
            }
            if let component = try? MeshInstancesComponent(mesh: mesh, instances: data) {
                entity.components.set(component)
                entity.isEnabled = true
            }
        }
    }

    func setBrightness(_ brightness: Float) {
        for (state, entity) in groups {
            entity.model?.materials = [material(for: state, brightness: brightness)]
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
