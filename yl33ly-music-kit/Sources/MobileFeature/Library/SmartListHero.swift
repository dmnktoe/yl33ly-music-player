#if os(iOS)
import DesignSystem
import yl33lyMusicCore
import SwiftUI
import Tokens

struct SmartListHero<Content: View>: View {
    let tint: Color
    let buttonTint: Color
    let ids: [String]
    let playback: Playback
    @ViewBuilder let content: Content

    @Environment(\.horizontalSizeClass) private var sizeClass

    var body: some View {
        let isCurrent = playback.isPlaying(fromAnyOrderOf: ids)
        VStack(spacing: Spacing.xl) {
            VStack(spacing: Spacing.l) {
                content
            }
            .frame(minHeight: sizeClass == .compact ? Self.contentHeight : Self.contentHeightRegular)
            PlayShuffleButtons(
                emphasis: .tinted(buttonTint),
                isPlaying: isCurrent && playback.isPlaying,
                play: { if isCurrent { playback.togglePlayPause() } else { playback.playInOrder(ids) } },
                shuffle: { playback.playShuffled(ids) }
            )
            .frame(maxWidth: Self.buttonsMaxWidth)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, SmartListHeroMetrics.margin)
        .padding(.top, Spacing.l)
        .padding(.bottom, Spacing.xl)
        .heroWash(tint)
    }

    private static var contentHeight: CGFloat { 268 }
    private static var contentHeightRegular: CGFloat { 332 }
    private static var buttonsMaxWidth: CGFloat { 520 }
}

enum SmartListHeroMetrics {
    static let margin: CGFloat = Spacing.l + Spacing.xs
}
#endif
