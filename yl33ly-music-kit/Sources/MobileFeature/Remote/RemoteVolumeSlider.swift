#if os(iOS)
import RemoteLink
import SwiftUI
import Tokens

struct RemoteVolumeSlider: View {
    let device: RemoteDevice

    @State private var drag: Double?
    @State private var dragStart: Double?
    @State private var sent: Double?

    var body: some View {
        let volume = drag ?? device.player.volume
        HStack(spacing: Spacing.m) {
            Image(systemName: "speaker.fill")
                .accessibilityHidden(true)
            GeometryReader { proxy in
                let travel = max(proxy.size.width - Self.thumb, 1)
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(.white.opacity(Self.emptyOpacity))
                        .frame(height: Self.track)
                    Capsule()
                        .fill(.white.opacity(Self.filledOpacity))
                        .frame(width: Self.thumb / 2 + travel * volume, height: Self.track)
                    Circle()
                        .fill(.white)
                        .frame(width: Self.thumb, height: Self.thumb)
                        .elevation(.control)
                        .offset(x: travel * volume)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                .contentShape(.rect)
                .gesture(
                    DragGesture(minimumDistance: 0)
                        .onChanged { value in
                            let start = dragStart ?? volume
                            dragStart = start
                            let target = min(max(start + value.translation.width / travel, 0), 1)
                            drag = target
                            guard abs(target - (sent ?? -1)) >= Self.step else { return }
                            sent = target
                            device.send(.setVolume(target))
                        }
                        .onEnded { _ in
                            if let drag, drag != sent { device.send(.setVolume(drag)) }
                            drag = nil
                            dragStart = nil
                            sent = nil
                        }
                )
            }
            .frame(height: Self.height)
            .accessibilityElement()
            .accessibilityLabel("Volume")
            .accessibilityValue(Text(volume, format: .percent.precision(.fractionLength(0))))
            .accessibilityAdjustableAction { direction in
                switch direction {
                case .increment: device.send(.setVolume(min(volume + Self.accessibilityStep, 1)))
                case .decrement: device.send(.setVolume(max(volume - Self.accessibilityStep, 0)))
                @unknown default: break
                }
            }
            Image(systemName: "speaker.wave.3.fill")
                .accessibilityHidden(true)
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .sensoryFeedback(.impact(weight: .light), trigger: drag != nil) { old, new in !old && new }
    }

    private static let height: CGFloat = 24
    private static let track: CGFloat = 4
    private static let thumb: CGFloat = 14
    private static let filledOpacity = 0.7
    private static let emptyOpacity = 0.2
    private static let step = 0.01
    private static let accessibilityStep = 0.1
}
#endif
