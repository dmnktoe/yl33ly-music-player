import SwiftUI

public struct LiveLevelIndicator: View {
    let isAnimating: Bool
    let levels: () -> [Float]?

    public init(isAnimating: Bool, levels: @escaping () -> [Float]?) {
        self.isAnimating = isAnimating
        self.levels = levels
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public var body: some View {
        let paused = !isAnimating || reduceMotion
        TimelineView(.animation(minimumInterval: Self.frameInterval, paused: paused)) { _ in
            let heights = paused ? Self.resting : levels()?.map { Self.height($0) } ?? Self.resting
            Canvas { canvas, size in
                let count = heights.count
                let gap = size.width * Self.gapShare
                let width = (size.width - gap * CGFloat(count - 1)) / CGFloat(count)
                for (index, share) in heights.enumerated() {
                    let height = max(size.height * share, width)
                    let rect = CGRect(
                        x: CGFloat(index) * (width + gap), y: (size.height - height) / 2,
                        width: width, height: height
                    )
                    canvas.fill(Path(roundedRect: rect, cornerRadius: width / 2), with: .foreground)
                }
            }
        }
        .accessibilityHidden(true)
    }

    private static func height(_ level: Float) -> CGFloat {
        floor + (1 - floor) * CGFloat(min(max(level, 0), 1))
    }

    private static let resting: [CGFloat] = [0.32, 0.53, 0.7, 0.53, 0.32]
    private static let floor: CGFloat = 0.15
    private static let gapShare: CGFloat = 0.11
    private static let frameInterval = 1.0 / 60
}
