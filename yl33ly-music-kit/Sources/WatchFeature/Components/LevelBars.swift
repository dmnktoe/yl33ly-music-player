#if os(watchOS)
import Foundation
import SwiftUI

struct LevelBars: View {
    var isAnimating: Bool

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced

    private var isMoving: Bool { isAnimating && !reduceMotion && !isLuminanceReduced }

    var body: some View {
        TimelineView(.animation(minimumInterval: Self.frameInterval, paused: !isMoving)) { context in
            let time = context.date.timeIntervalSinceReferenceDate
            HStack(alignment: .bottom, spacing: Self.gap) {
                ForEach(Self.speeds.indices, id: \.self) { index in
                    Capsule()
                        .frame(width: Self.barWidth, height: Self.height * level(index, at: time))
                }
            }
            .frame(height: Self.height, alignment: .bottom)
        }
        .accessibilityHidden(true)
    }

    private func level(_ index: Int, at time: Double) -> CGFloat {
        guard isMoving else { return Self.rest[index] }
        let wave = abs(sin(time * Self.speeds[index] + Double(index) * Self.offset))
        return Self.minimumLevel + (1 - Self.minimumLevel) * wave
    }

    private static let speeds: [Double] = [5.1, 3.7, 4.4]
    private static let rest: [CGFloat] = [0.45, 0.8, 0.6]
    private static let offset = 1.7
    private static let minimumLevel: CGFloat = 0.3
    private static let frameInterval = 1.0 / 15
    private static let height: CGFloat = 13
    private static let barWidth: CGFloat = 3
    private static let gap: CGFloat = 2
}
#endif
