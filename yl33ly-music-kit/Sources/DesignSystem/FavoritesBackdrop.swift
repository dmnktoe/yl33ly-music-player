import SwiftUI
import Tokens

public struct FavoritesBackdrop: View {
    let glowCenter: UnitPoint
    let glowRadius: CGFloat

    public init(glowCenter: UnitPoint = .bottomTrailing, glowRadius: CGFloat = 520) {
        self.glowCenter = glowCenter
        self.glowRadius = glowRadius
    }

    public var body: some View {
        ZStack {
            LinearGradient(colors: [Palette.favoritesNight, Palette.favoritesDepth], startPoint: .top, endPoint: .bottom)
            RadialGradient(
                colors: [Palette.favorite.opacity(Self.glow), .clear],
                center: glowCenter, startRadius: 0, endRadius: glowRadius
            )
        }
        .accessibilityHidden(true)
    }

    private static let glow = 0.4
}
