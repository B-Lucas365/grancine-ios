import RealityKit
import simd
import UIKit

@MainActor
final class CameraRig {
    struct Pose {
        var eye: SIMD3<Float>
        var target: SIMD3<Float>
        var fieldOfView: Float

        func mixed(with other: Pose, _ t: Float) -> Pose {
            Pose(
                eye: simd_mix(eye, other.eye, SIMD3(repeating: t)),
                target: simd_mix(target, other.target, SIMD3(repeating: t)),
                fieldOfView: fieldOfView + (other.fieldOfView - fieldOfView) * t
            )
        }
    }

    struct Orbit {
        var yaw: Float = 0.45
        var pitch: Float = 0.62
        var distance: Float = 56
        let target: SIMD3<Float> = [-0.4, -4.6, 9.6]
        let fieldOfView: Float = 32

        var pose: Pose {
            let direction = SIMD3<Float>(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
            return Pose(eye: target + direction * distance, target: target, fieldOfView: fieldOfView)
        }
    }

    let entity = Entity()
    private(set) var pose: Pose
    var orbit = Orbit()
    private var gestureStart: Orbit?
    private var animation: Task<Void, Never>?

    init() {
        pose = Orbit(yaw: 0, pitch: 1.35, distance: 46).pose
        var camera = PerspectiveCameraComponent(near: 0.05, far: 200, fieldOfViewInDegrees: pose.fieldOfView)
        camera.fieldOfViewOrientation = .horizontal
        entity.components.set(camera)
        apply(pose)
    }

    func move(to target: Pose, duration: Double) {
        animation?.cancel()
        guard duration > 0, !UIAccessibility.isReduceMotionEnabled else {
            apply(target)
            return
        }
        let start = pose
        animation = Task { [weak self] in
            let clock = ContinuousClock()
            let began = clock.now
            while !Task.isCancelled {
                let progress = min(1, (clock.now - began) / .seconds(duration))
                self?.apply(start.mixed(with: target, Self.ease(Float(progress))))
                if progress >= 1 { break }
                try? await Task.sleep(for: .milliseconds(8))
            }
        }
    }

    func showMap(duration: Double = 1.1) {
        move(to: orbit.pose, duration: duration)
    }

    func dragMap(by translation: CGSize) {
        let start = gestureStart ?? orbit
        gestureStart = start
        orbit.yaw = max(-1.0, min(1.0, start.yaw - Float(translation.width) / 360))
        orbit.pitch = max(0.3, min(1.3, start.pitch + Float(translation.height) / 460))
        animation?.cancel()
        apply(orbit.pose)
    }

    func zoomMap(by scale: CGFloat) {
        let start = gestureStart ?? orbit
        gestureStart = start
        orbit.distance = max(20, min(56, start.distance / Float(scale)))
        animation?.cancel()
        apply(orbit.pose)
    }

    func endGesture() {
        gestureStart = nil
    }

    func ray(through point: CGPoint, in size: CGSize) -> (origin: SIMD3<Float>, direction: SIMD3<Float>) {
        let tanX = tan(pose.fieldOfView * .pi / 360)
        let tanY = tanX * Float(size.height / size.width)
        let x = Float(point.x / size.width) * 2 - 1
        let y = 1 - Float(point.y / size.height) * 2
        let local = simd_normalize(SIMD3<Float>(x * tanX, y * tanY, -1))
        return (entity.position, simd_normalize(entity.orientation.act(local)))
    }

    private func apply(_ pose: Pose) {
        self.pose = pose
        entity.transform = Self.look(from: pose.eye, at: pose.target)
        entity.components[PerspectiveCameraComponent.self]?.fieldOfViewInDegrees = pose.fieldOfView
    }

    static func look(from eye: SIMD3<Float>, at target: SIMD3<Float>) -> Transform {
        let z = -simd_normalize(target - eye)
        let x = simd_normalize(simd_cross([0, 1, 0], z))
        let y = simd_cross(z, x)
        return Transform(scale: .one, rotation: simd_quatf(simd_float3x3(columns: (x, y, z))), translation: eye)
    }

    private static func ease(_ t: Float) -> Float {
        t < 0.5 ? 4 * t * t * t : 1 - pow(-2 * t + 2, 3) / 2
    }
}
