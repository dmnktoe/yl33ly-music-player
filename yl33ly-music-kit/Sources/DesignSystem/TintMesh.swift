import SwiftUI

public struct TintMesh: View {
    let tint: Color
    let second: Color

    @Environment(\.colorScheme) private var colorScheme

    public init(_ tint: Color, second: Color? = nil) {
        self.tint = tint
        self.second = second ?? tint
    }

    public var body: some View {
        MeshGradient(
            width: 4, height: 3, points: Self.points,
            colors: [
                shade(tint, 0.35), shade(tint, 0.25), shade(tint, 0.7), shade(second, 0.55),
                shade(tint, 0.25), shade(tint, 0.3), shade(tint, 1), shade(second, 0.7),
                shade(tint, 0.4), shade(tint, 0.2), shade(tint, 0.45), shade(second, 0.4)
            ],
            smoothsColors: true, colorSpace: .perceptual
        )
        .accessibilityHidden(true)
    }

    private var isLight: Bool { colorScheme == .light }

    private func shade(_ color: Color, _ share: Double) -> Color {
        let base = isLight ? Color.white : Color(white: Self.darkBase)
        return base.mix(with: color, by: share * (isLight ? Self.lightStrength : Self.darkStrength))
    }

    private static let points: [SIMD2<Float>] = [
        [0, 0], [0.42, 0], [0.75, 0], [1, 0],
        [0, 0.4], [0.34, 0.75], [0.7, 0.35], [1, 0.6],
        [0, 1], [0.25, 1], [0.6, 1], [1, 1]
    ]
    private static let darkBase = 0.09
    private static let lightStrength = 0.38
    private static let darkStrength = 0.4
}
