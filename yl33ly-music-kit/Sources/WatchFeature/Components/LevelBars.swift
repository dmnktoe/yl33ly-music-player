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
            Canvas { canvas, size in
                let count = Self.periods.count
                let gap = size.width * Self.gapShare
                let width = (size.width - gap * CGFloat(count - 1)) / CGFloat(count)
                for index in 0..<count {
                    let level = Self.envelope[index] * (isMoving ? Self.level(index, at: time) : Self.restingLevel)
                    let height = max(size.height * level, width)
                    let rect = CGRect(
                        x: CGFloat(index) * (width + gap), y: (size.height - height) / 2,
                        width: width, height: height
                    )
                    canvas.fill(Path(roundedRect: rect, cornerRadius: width / 2), with: .foreground)
                }
            }
        }
        .frame(width: Self.width, height: Self.height)
        .accessibilityHidden(true)
    }

    private static func level(_ index: Int, at time: TimeInterval) -> CGFloat {
        let beat = time / periods[index] + offsets[index]
        let step = beat.rounded(.down)
        let progress = beat - step
        let eased = progress * progress * (3 - 2 * progress)
        let from = target(index, step: Int(step))
        let to = target(index, step: Int(step) + 1)
        return from + (to - from) * CGFloat(eased)
    }

    private static func target(_ index: Int, step: Int) -> CGFloat {
        var hash = UInt64(bitPattern: Int64(step)) &* 0x9E37_79B9_7F4A_7C15 ^ UInt64(index + 1) &* 0xBF58_476D_1CE4_E5B9
        hash ^= hash >> 31
        hash = hash &* 0x94D0_49BB_1331_11EB
        hash ^= hash >> 29
        let unit = CGFloat(hash % 10_000) / 10_000
        return floor + (1 - floor) * unit
    }

    private static let envelope: [CGFloat] = [0.45, 0.75, 1, 0.75, 0.45]
    private static let periods: [Double] = [0.29, 0.23, 0.26, 0.21, 0.31]
    private static let offsets: [Double] = [0, 0.53, 0.17, 0.71, 0.37]
    private static let restingLevel: CGFloat = 0.7
    private static let floor: CGFloat = 0.35
    private static let gapShare: CGFloat = 0.11
    private static let frameInterval = 1.0 / 30
    private static let width: CGFloat = 18
    private static let height: CGFloat = 14
}
#endif
