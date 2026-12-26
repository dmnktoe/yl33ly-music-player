import SwiftUI

public struct TintGradient: View {
    let tint: Color

    @Environment(\.colorScheme) private var colorScheme

    public init(_ tint: Color) {
        self.tint = tint
    }

    public var body: some View {
        LinearGradient(
            colors: [
                tint.mix(with: base, by: isLight ? Self.lightLeading : Self.darkLeading, in: .device),
                tint.mix(with: base, by: isLight ? Self.lightTrailing : Self.darkTrailing, in: .device)
            ],
            startPoint: .bottomLeading, endPoint: .topTrailing
        )
        .accessibilityHidden(true)
    }

    private var isLight: Bool { colorScheme == .light }
    private var base: Color { isLight ? .white : .black }

    private static let darkLeading = 0.78
    private static let darkTrailing = 0.51
    private static let lightLeading = 0.84
    private static let lightTrailing = 0.46
}
