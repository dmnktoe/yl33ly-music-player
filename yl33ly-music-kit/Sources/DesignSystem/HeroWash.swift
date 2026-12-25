import SwiftUI
import Tokens

public struct HeroWash: View {
    let color: Color
    let reach: CGFloat

    @Environment(\.colorScheme) private var colorScheme

    public init(_ color: Color, reach: CGFloat) {
        self.color = color
        self.reach = reach
    }

    public var body: some View {
        VStack(spacing: 0) {
            color.opacity(strength)
                .frame(height: reach)
            LinearGradient(
                stops: [
                    .init(color: color.opacity(strength), location: 0),
                    .init(color: color.opacity(strength * Self.middleShare), location: Self.middle),
                    .init(color: color.opacity(0), location: 1)
                ],
                startPoint: .top, endPoint: .bottom
            )
        }
        .padding(.top, -reach)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private var strength: Double { colorScheme == .dark ? Self.darkStrength : Self.lightStrength }

    private static let darkStrength = 0.42
    private static let lightStrength = 0.36
    private static let middle = 0.55
    private static let middleShare = 0.55
}
