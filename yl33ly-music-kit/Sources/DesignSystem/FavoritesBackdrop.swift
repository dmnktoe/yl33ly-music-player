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
            LinearGradient(colors: [Self.night, Self.plum], startPoint: .top, endPoint: .bottom)
            RadialGradient(
                colors: [Palette.favorite.opacity(Self.glow), .clear],
                center: glowCenter, startRadius: 0, endRadius: glowRadius
            )
        }
        .accessibilityHidden(true)
    }

    public static let night = Color(red: 0.06, green: 0.02, blue: 0.06)
    public static let plum = Color(red: 0.24, green: 0.03, blue: 0.15)

    private static let glow = 0.4
}
