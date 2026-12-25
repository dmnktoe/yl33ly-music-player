import SwiftUI
import Tokens

private struct HeroWash: View {
    let color: Color

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        VStack(spacing: 0) {
            color.opacity(strength)
                .frame(height: Self.reach)
            LinearGradient(
                stops: [
                    .init(color: color.opacity(strength), location: 0),
                    .init(color: color.opacity(strength * Self.middleShare), location: Self.middle),
                    .init(color: color.opacity(0), location: 1)
                ],
                startPoint: .top, endPoint: .bottom
            )
            .frame(height: Self.length)
        }
        .padding(.top, -Self.reach)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private var strength: Double { colorScheme == .dark ? Self.darkStrength : Self.lightStrength }

    private static let reach: CGFloat = 600
    private static let length: CGFloat = 300
    private static let darkStrength = 0.42
    private static let lightStrength = 0.36
    private static let middle = 0.55
    private static let middleShare = 0.55
}

extension View {
    public func heroWash(_ color: Color) -> some View {
        background(alignment: .top) { HeroWash(color: color) }
    }
}
