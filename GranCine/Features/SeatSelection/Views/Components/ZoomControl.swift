import SwiftUI

struct ZoomControl: View {
    let camera: CameraRig

    var body: some View {
        HStack(spacing: 0) {
            Button { camera.stepOverheadZoom(1 / 1.6) } label: {
                Image(systemName: "minus.magnifyingglass").frame(width: 46, height: 42)
            }
            .accessibilityLabel("Afastar")
            Divider().frame(height: 20)
            Button { camera.stepOverheadZoom(1.6) } label: {
                Image(systemName: "plus.magnifyingglass").frame(width: 46, height: 42)
            }
            .accessibilityLabel("Aproximar")
        }
        .font(.body.weight(.semibold))
        .buttonStyle(.plain)
        .glassEffect(.regular.interactive(), in: .capsule)
    }
}
