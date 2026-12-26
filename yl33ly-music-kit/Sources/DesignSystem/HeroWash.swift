import SwiftUI
import Tokens

private struct HeroWash: View {
    let color: Color
    let second: Color?

    var body: some View {
        VStack(spacing: 0) {
            TintMesh(color, second: second)
                .scaleEffect(y: -1)
            TintMesh(color, second: second)
                .mask {
                    LinearGradient(
                        stops: [
                            .init(color: .black, location: 0),
                            .init(color: .black, location: Self.fadeStart),
                            .init(color: .black.opacity(Self.middleShare), location: Self.middle),
                            .init(color: .clear, location: 1)
                        ],
                        startPoint: .top, endPoint: .bottom
                    )
                }
        }
        .frame(height: Self.height * 2)
        .padding(.top, -(Self.height + Self.barReach))
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private static let height: CGFloat = 440
    private static let barReach: CGFloat = 120
    private static let fadeStart = 0.35
    private static let middle = 0.7
    private static let middleShare = 0.5
}

extension View {
    public func heroWash(_ color: Color, second: Color? = nil) -> some View {
        background(alignment: .top) { HeroWash(color: color, second: second) }
    }

    public func heroWash(_ colors: [Color]) -> some View {
        background(alignment: .top) {
            ZStack {
                if let first = colors.first {
                    HeroWash(color: first, second: colors.dropFirst().first)
                        .transition(.opacity)
                }
            }
            .animation(Motion.standard, value: colors)
        }
    }
}
