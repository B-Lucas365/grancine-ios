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
        var yaw: Float = 0
        var pitch: Float = 0.6
        var distance: Float = 14.5
        let target: SIMD3<Float> = [0, 0.6, 8.6]
        let fieldOfView: Float = 62

        var pose: Pose {
            let direction = SIMD3<Float>(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch))
            let eye = simd_clamp(target + direction * distance, [-7.2, 2.5, 4], [7.2, 7.5, 20.9])
            return Pose(eye: eye, target: target, fieldOfView: fieldOfView)
        }
    }

    static let overhead = Pose(eye: [0, 33, 16.6], target: [0, 0.5, 14.8], fieldOfView: 38)

    let entity = Entity()
    private(set) var pose: Pose
    var orbit = Orbit()
    private var gestureStart: Orbit?
    private var seatPose: Pose?
    private var overheadZoom: Float = 1
    private var overheadPan = SIMD2<Float>.zero
    private var overheadStart: (zoom: Float, pan: SIMD2<Float>)?
    private var look = SIMD2<Float>.zero
    private var lookStart: SIMD2<Float>?
    private var animation: Task<Void, Never>?

    init() {
        pose = Orbit(yaw: 0, pitch: 0.95, distance: 13).pose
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

    private var overheadPose: Pose {
        let offset = SIMD3<Float>(overheadPan.x, 0, overheadPan.y)
        return Pose(eye: Self.overhead.eye + offset, target: Self.overhead.target + offset, fieldOfView: Self.overhead.fieldOfView / overheadZoom)
    }

    func showOverhead(duration: Double) {
        seatPose = nil
        overheadZoom = 1
        overheadPan = .zero
        move(to: overheadPose, duration: duration)
    }

    func zoomOverhead(by scale: CGFloat) {
        let start = overheadStart ?? (overheadZoom, overheadPan)
        overheadStart = start
        overheadZoom = max(1, min(3.5, start.zoom * Float(scale)))
        clampPan()
        animation?.cancel()
        apply(overheadPose)
    }

    func stepOverheadZoom(_ factor: Float) {
        overheadZoom = max(1, min(3.5, overheadZoom * factor))
        clampPan()
        move(to: overheadPose, duration: 0.35)
    }

    func panOverhead(by translation: CGSize, viewWidth: CGFloat) {
        guard overheadZoom > 1 else { return }
        let start = overheadStart ?? (overheadZoom, overheadPan)
        overheadStart = start
        let height = Self.overhead.eye.y - Self.overhead.target.y
        let metersPerPoint = 2 * height * tan(pose.fieldOfView * .pi / 360) / Float(viewWidth)
        overheadPan = start.pan - SIMD2(Float(translation.width), Float(translation.height)) * metersPerPoint
        clampPan()
        animation?.cancel()
        apply(overheadPose)
    }

    private func clampPan() {
        let reach = 1 - 1 / overheadZoom
        overheadPan = simd_clamp(overheadPan, SIMD2(-8, -11) * reach, SIMD2(8, 11) * reach)
    }

    func showMap(duration: Double = 1.1) {
        seatPose = nil
        move(to: orbit.pose, duration: duration)
    }

    func showSeat(_ pose: Pose, duration: Double) {
        seatPose = pose
        look = .zero
        move(to: pose, duration: duration)
    }

    func lookAround(by translation: CGSize) {
        guard let base = seatPose else { return }
        let start = lookStart ?? look
        lookStart = start
        look.x = max(-0.75, min(0.75, start.x + Float(translation.width) / 320))
        look.y = max(-0.4, min(0.3, start.y + Float(translation.height) / 420))
        animation?.cancel()
        let direction = base.target - base.eye
        let right = simd_normalize(simd_cross(direction, [0, 1, 0]))
        let turned = simd_quatf(angle: look.x, axis: [0, 1, 0]).act(simd_quatf(angle: look.y, axis: right).act(direction))
        apply(Pose(eye: base.eye, target: base.eye + turned, fieldOfView: base.fieldOfView))
    }

    func dragMap(by translation: CGSize) {
        let start = gestureStart ?? orbit
        gestureStart = start
        orbit.yaw = max(-0.55, min(0.55, start.yaw - Float(translation.width) / 420))
        orbit.pitch = max(0.28, min(0.95, start.pitch + Float(translation.height) / 520))
        animation?.cancel()
        apply(orbit.pose)
    }

    func zoomMap(by scale: CGFloat) {
        let start = gestureStart ?? orbit
        gestureStart = start
        orbit.distance = max(6, min(15, start.distance / Float(scale)))
        animation?.cancel()
        apply(orbit.pose)
    }

    func endGesture() {
        gestureStart = nil
        lookStart = nil
        overheadStart = nil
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
