#if os(watchOS)
import SwiftUI

struct ProgressRing: View {
    let progress: Double
    let lineWidth: CGFloat

    var body: some View {
        ZStack {
            Circle()
                .stroke(.white.opacity(Self.trackOpacity), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(.white, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
        .padding(lineWidth / 2)
        .animation(.linear(duration: Self.step), value: progress)
        .accessibilityHidden(true)
    }

    private static let trackOpacity = 0.18
    private static let step = 1.0
}

struct SpinningRing: View {
    let lineWidth: CGFloat

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.isLuminanceReduced) private var isLuminanceReduced

    var body: some View {
        TimelineView(.animation(paused: reduceMotion || isLuminanceReduced)) { context in
            let turn = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: Self.period) / Self.period
            ZStack {
                Circle()
                    .stroke(.white.opacity(Self.trackOpacity), lineWidth: lineWidth)
                Circle()
                    .trim(from: 0, to: Self.arc)
                    .stroke(.white, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                    .rotationEffect(.degrees(turn * 360 - 90))
            }
            .padding(lineWidth / 2)
        }
        .accessibilityHidden(true)
    }

    private static let arc: CGFloat = 0.28
    private static let trackOpacity = 0.18
    private static let period: Double = 0.9
}

struct PressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? Self.pressedScale : 1)
            .opacity(configuration.isPressed ? Self.pressedOpacity : 1)
            .animation(.snappy(duration: Self.duration), value: configuration.isPressed)
    }

    private static let pressedScale: CGFloat = 0.88
    private static let pressedOpacity = 0.7
    private static let duration = 0.15
}
#endif
