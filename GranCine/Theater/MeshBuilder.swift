import RealityKit
import simd

struct MeshBuilder {
    private var positions: [SIMD3<Float>] = []
    private var normals: [SIMD3<Float>] = []
    private var indices: [UInt32] = []

    private static let faces: [(n: SIMD3<Float>, u: SIMD3<Float>, v: SIMD3<Float>)] = [
        ([1, 0, 0], [0, 0, -1], [0, 1, 0]), ([-1, 0, 0], [0, 0, 1], [0, 1, 0]),
        ([0, 1, 0], [1, 0, 0], [0, 0, -1]), ([0, -1, 0], [1, 0, 0], [0, 0, 1]),
        ([0, 0, 1], [1, 0, 0], [0, 1, 0]), ([0, 0, -1], [-1, 0, 0], [0, 1, 0]),
    ]

    var isEmpty: Bool { indices.isEmpty }

    mutating func box(_ size: SIMD3<Float>, at center: SIMD3<Float>, rotationX: Float = 0) {
        let h = size / 2
        let q = simd_quatf(angle: rotationX, axis: [1, 0, 0])
        for f in Self.faces {
            let base = UInt32(positions.count)
            let c = f.n * h, du = f.u * h, dv = f.v * h
            for p in [c - du - dv, c + du - dv, c + du + dv, c - du + dv] {
                positions.append(q.act(p) + center)
                normals.append(q.act(f.n))
            }
            indices += [base, base + 1, base + 2, base, base + 2, base + 3]
        }
    }

    mutating func quad(at c: SIMD3<Float>, u: SIMD3<Float>, v: SIMD3<Float>) {
        let base = UInt32(positions.count)
        let n = simd_normalize(simd_cross(u, v))
        for p in [c - u - v, c + u - v, c + u + v, c - u + v] {
            positions.append(p)
            normals.append(n)
        }
        indices += [base, base + 1, base + 2, base, base + 2, base + 3]
    }

    @MainActor func mesh(named name: String) throws -> MeshResource {
        var d = MeshDescriptor(name: name)
        d.positions = MeshBuffer(positions)
        d.normals = MeshBuffer(normals)
        d.primitives = .triangles(indices)
        return try MeshResource.generate(from: [d])
    }
}
