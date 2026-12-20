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

    static let fabric = Theme.Seat.available

    static func color(for state: SeatMap.State) -> UIColor {
        switch state {
        case .available: Theme.Seat.available
        case .occupied: Theme.Seat.occupied
        case .selected: Theme.Seat.selected
        }
    }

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
        let tint = (natural ? Self.fabric : Self.color(for: state)).scaled(by: CGFloat(brightness))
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
