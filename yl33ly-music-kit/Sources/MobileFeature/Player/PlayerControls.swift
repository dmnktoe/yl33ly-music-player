#if os(iOS)
import DesignSystem
import yl33lyMusicCore
import SwiftUI
import Tokens

struct PlayerFavoriteHeart: View {
    let isStarred: Bool
    let setStarred: (Bool) -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var additions = 0
    @State private var removals = 0

    var body: some View {
        Button {
            if isStarred {
                removals += 1
            } else {
                additions += 1
            }
            setStarred(!isStarred)
        } label: {
            if reduceMotion {
                Image(systemName: isStarred ? "heart.fill" : "heart")
                    .contentTransition(.identity)
            } else {
                ZStack {
                    Image(systemName: "heart")
                        .keyframeAnimator(initialValue: CGFloat(1), trigger: removals) { content, scale in
                            content.scaleEffect(scale)
                        } keyframes: { _ in
                            CubicKeyframe(0.86, duration: 0.08)
                            CubicKeyframe(1, duration: 0.16)
                        }
                        .opacity(isStarred ? 0 : 1)
                    Image(systemName: "heart.fill")
                        .symbolEffect(.bounce.up, options: .speed(1.5), value: additions)
                        .opacity(isStarred ? 1 : 0)
                }
            }
        }
        .buttonStyle(PlayerCircleStyle(highlight: isStarred ? Palette.favorite : nil))
        .overlay {
            if !reduceMotion {
                Color.clear
                    .keyframeAnimator(initialValue: CGFloat.zero, trigger: additions) { content, phase in
                        content.overlay { HeartBloom(phase: phase) }
                    } keyframes: { _ in
                        MoveKeyframe(0)
                        LinearKeyframe(1, duration: 0.44)
                    }
                    .opacity(isStarred ? 1 : 0)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityLabel(isStarred ? Text("Remove from Favorites") : Text("Add to Favorites"))
    }
}

private struct HeartBloom: View {
    let phase: CGFloat

    var body: some View {
        let travel = 1 - (1 - phase) * (1 - phase)
        let intensity = max(0, sin(phase * .pi))
        ZStack {
            Circle()
                .stroke(Palette.favorite, lineWidth: 1.5 * (1 - phase))
                .scaleEffect(0.52 + travel * 0.68)
                .opacity(0.55 * intensity)
            ForEach(0..<6, id: \.self) { index in
                Circle()
                    .fill(Palette.favorite.mix(with: .white, by: index.isMultiple(of: 2) ? 0.32 : 0.12))
                    .frame(width: 2.5, height: 2.5)
                    .scaleEffect(intensity)
                    .offset(y: -11 - 12 * travel)
                    .rotationEffect(.degrees(Double(index) * 60 + 15))
            }
        }
    }
}

struct PlayerCircleLabel: ViewModifier {
    var highlight: Color?

    func body(content: Content) -> some View {
        content
            .font(.body.weight(.semibold))
            .foregroundStyle(highlight.map(AnyShapeStyle.init) ?? AnyShapeStyle(.primary))
            .frame(width: Self.side, height: Self.side)
            .background(.white.opacity(Self.fillOpacity), in: .circle)
    }

    static let side: CGFloat = 34
    static let fillOpacity = 0.16
}

struct PlayerCircleStyle: ButtonStyle {
    var highlight: Color?

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .modifier(PlayerCircleLabel(highlight: highlight))
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

struct PlayerToggleStyle: ButtonStyle {
    let isOn: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(isOn ? AnyShapeStyle(.primary) : AnyShapeStyle(.secondary))
            .padding(Spacing.xs + Spacing.xxs)
            .background(.white.opacity(isOn ? PlayerCircleLabel.fillOpacity : 0), in: .rect(cornerRadius: Radius.tile, style: .continuous))
            .opacity(configuration.isPressed ? 0.6 : 1)
    }
}

struct PlayerTimeline {
    var duration: TimeInterval
    var isRunning: Bool
    var isLoading: Bool
    var isEnabled: Bool
    var downloaded: Double?
    var position: (Date) -> TimeInterval
    var seek: (TimeInterval) -> Void
}

extension PlayerTimeline {
    init(_ playback: Playback) {
        self.init(
            duration: playback.duration, isRunning: playback.isPositionRunning, isLoading: playback.status == .loading,
            isEnabled: playback.track != nil, downloaded: playback.downloaded,
            position: { playback.position(at: $0) }, seek: { playback.seek(to: $0) }
        )
    }
}

struct PlayerScrubber: View {
    let timeline: () -> PlayerTimeline

    @AppStorage(SettingsKey.mobileShowsRemaining, store: AppProfile.defaults) private var showsRemaining = true
    @State private var scrub: TimeInterval?
    @State private var scrubStart: TimeInterval?

    private static let barHeight: CGFloat = 6
    private static let activeBarHeight: CGFloat = 12
    private static let touchHeight: CGFloat = 28
    private static let accessibilityStep: TimeInterval = 15
    private static let bufferedOpacity = 0.14

    var body: some View {
        let current = timeline()
        TimelineView(.animation(minimumInterval: 0.25, paused: !current.isRunning)) { context in
            scrubber(current, at: current.position(context.date))
        }
    }

    private func scrubber(_ timeline: PlayerTimeline, at playbackPosition: TimeInterval) -> some View {
        let duration = max(timeline.duration, 1)
        let position = min(scrub ?? playbackPosition, duration)
        let isScrubbing = scrub != nil
        let isPinned = scrub.map { $0 <= 0 || $0 >= duration } ?? false
        let isLoading = timeline.isLoading

        return VStack(spacing: Spacing.s) {
            GeometryReader { proxy in
                let width = max(proxy.size.width, 1)
                Capsule()
                    .fill(.white.opacity(0.22))
                    .overlay(alignment: .leading) {
                        if let downloaded = timeline.downloaded, downloaded < 1 {
                            Rectangle()
                                .fill(.white.opacity(Self.bufferedOpacity))
                                .frame(width: width * downloaded)
                        }
                    }
                    .overlay {
                        if isLoading { LoadingSweep() }
                    }
                    .overlay(alignment: .leading) {
                        Rectangle()
                            .fill(.white.opacity(isScrubbing ? 1 : 0.8))
                            .frame(width: width * position / duration)
                    }
                    .clipShape(.capsule)
                    .frame(height: isScrubbing ? Self.activeBarHeight : Self.barHeight)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .contentShape(.rect)
                    .gesture(
                        DragGesture(minimumDistance: 0)
                            .onChanged { value in
                                let start = scrubStart ?? position
                                scrubStart = start
                                scrub = min(max(start + value.translation.width / width * duration, 0), duration)
                            }
                            .onEnded { _ in
                                if let scrub { timeline.seek(scrub) }
                                scrub = nil
                                scrubStart = nil
                            }
                    )
            }
            .frame(height: Self.touchHeight)
            .padding(.horizontal, isScrubbing ? -Spacing.xs : 0)
            .animation(Motion.quick, value: isScrubbing)
            .sensoryFeedback(.impact(weight: .light), trigger: isScrubbing) { old, new in !old && new }
            .sensoryFeedback(.impact(flexibility: .rigid), trigger: isPinned) { old, new in !old && new }
            .disabled(!timeline.isEnabled)
            .accessibilityElement()
            .accessibilityLabel("Playback Position")
            .accessibilityValue(Formats.trackTime(seconds: Int(position)))
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: timeline.seek(min(position + Self.accessibilityStep, duration))
                case .decrement: timeline.seek(max(position - Self.accessibilityStep, 0))
                @unknown default: break
                }
            }

            HStack {
                Text(Formats.trackTime(seconds: Int(position)))
                Spacer()
                if isLoading {
                    Text("Loading…")
                        .skeletonShimmer()
                        .transition(.opacity)
                    Spacer()
                }
                Button {
                    showsRemaining.toggle()
                } label: {
                    Text(showsRemaining ? "−" + Formats.trackTime(seconds: Int(duration - position)) : Formats.trackTime(seconds: Int(duration)))
                        .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(showsRemaining ? Text("Remaining Time") : Text("Duration"))
                .accessibilityHint(Text("Switches between remaining time and duration"))
            }
            .font(.caption)
            .monospacedDigit()
            .foregroundStyle(isScrubbing ? .primary : .secondary)
            .animation(Motion.standard, value: isLoading)
        }
    }
}

private struct LoadingSweep: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation) { context in
            let phase = context.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: Self.period) / Self.period
            GeometryReader { proxy in
                let band = proxy.size.width * Self.bandFraction
                if reduceMotion {
                    Rectangle()
                        .fill(.white.opacity(Self.peakOpacity * (0.5 + 0.5 * sin(phase * 2 * .pi))))
                } else {
                    LinearGradient(
                        stops: [
                            .init(color: .white.opacity(0), location: 0),
                            .init(color: .white.opacity(Self.peakOpacity), location: 0.7),
                            .init(color: .white.opacity(0), location: 1),
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: band)
                    .offset(x: -band + (proxy.size.width + band) * Self.ease(phase))
                }
            }
        }
        .allowsHitTesting(false)
    }

    private static func ease(_ t: Double) -> Double {
        t < 0.5 ? 4 * t * t * t : 1 - pow(-2 * t + 2, 3) / 2
    }

    private static let period: Double = 1.4
    private static let bandFraction: CGFloat = 0.45
    private static let peakOpacity = 0.55
}
#endif
