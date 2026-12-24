#if os(iOS)
import DesignSystem
import SwiftUI
import Tokens

struct CardPlayButton: View {
    let isPlaying: Bool
    let label: Text
    let action: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Button(action: action) {
            PlayPauseLabel(isPlaying: isPlaying)
                .labelStyle(CardPlayLabelStyle())
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Palette.onAccent)
                .padding(.leading, Self.leadingPadding)
                .padding(.trailing, Self.trailingPadding)
                .frame(height: Self.height)
                .background(Palette.accent, in: .capsule)
                .animation(reduceMotion ? nil : Motion.standard, value: isPlaying)
                .padding(.vertical, Self.touchInset)
                .contentShape(.rect)
        }
        .buttonStyle(PressStyle())
        .accessibilityLabel(label)
    }

    static let height: CGFloat = 30
    static let touchInset: CGFloat = Spacing.s - 1
    private static let leadingPadding: CGFloat = Spacing.m
    private static let trailingPadding: CGFloat = Spacing.m + Spacing.xxs
}

private struct CardPlayLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Spacing.xs) {
            configuration.icon
            configuration.title
        }
    }
}
#endif
