import SwiftUI

extension View {
    public func textShimmer(isActive: Bool = true) -> some View {
        modifier(TextShimmer(isActive: isActive))
    }
}

struct TextShimmer: ViewModifier {
    let isActive: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content.mask {
            if isActive, !reduceMotion {
                TimelineView(.animation) { context in
                    let cycle = context.date.timeIntervalSinceReferenceDate
                        .truncatingRemainder(dividingBy: Self.period) / Self.period
                    let center = cycle * (1 + 2 * Self.reach) - Self.reach
                    LinearGradient(
                        colors: [.black.opacity(Self.restingOpacity), .black, .black.opacity(Self.restingOpacity)],
                        startPoint: UnitPoint(x: center - Self.reach, y: 0.5),
                        endPoint: UnitPoint(x: center + Self.reach, y: 0.5)
                    )
                }
            } else {
                Color.black
            }
        }
    }

    private static let restingOpacity = 0.55
    private static let reach = 0.5
    private static let period: TimeInterval = 4
}
