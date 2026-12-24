#if os(iOS)
import DesignSystem
import LibraryStore
import SwiftUI
import Tokens

struct SearchTopHit {
    let kind: String
    let title: String
    let subtitle: String
    let coverID: String?
    var isRound = false
    var isPlaying = false
    let open: () -> Void
    let play: () -> Void
}

struct SearchTopResult<Menu: View>: View {
    let hit: SearchTopHit
    let covers: CoverArtCache
    @ViewBuilder let menu: () -> Menu

    var body: some View {
        Button(action: hit.open) {
            SearchTopResultCard(hit: hit, covers: covers)
        }
        .buttonStyle(PressStyle())
        .overlay(alignment: .bottomLeading) {
            Button(action: hit.play) {
                PlayPauseLabel(isPlaying: hit.isPlaying)
                    .labelStyle(.titleAndIcon)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Palette.onAccent)
                    .padding(.horizontal, SearchTopResultCard.actionPadding)
                    .frame(height: SearchTopResultCard.actionHeight)
                    .background(Palette.accent, in: .capsule)
                    .padding(.vertical, SearchTopResultCard.actionTouchInset)
                    .contentShape(.rect)
            }
            .buttonStyle(PressStyle())
            .accessibilityLabel(hit.isPlaying ? Text("Pause") : Text("Play \(hit.title)"))
            .padding(.leading, SearchTopResultCard.actionLeading)
            .padding(.bottom, SearchTopResultCard.inset - SearchTopResultCard.actionTouchInset)
        }
        .contextMenu { menu() }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: [hit.kind, hit.title, hit.subtitle].filter { !$0.isEmpty }.joined(separator: ", ")))
        .accessibilityAddTraits(.isButton)
        .accessibilityAction(.default, hit.open)
        .accessibilityAction(named: hit.isPlaying ? Text("Pause") : Text("Play"), hit.play)
    }
}

private struct SearchTopResultCard: View {
    let hit: SearchTopHit
    let covers: CoverArtCache

    var body: some View {
        HStack(spacing: Self.gap) {
            artwork
                .frame(width: Self.coverSide, height: Self.coverSide)
                .shadow(
                    color: .black.opacity(Self.coverShadowOpacity), radius: Self.coverShadowRadius,
                    x: Self.coverShadowX, y: Self.coverShadowY
                )
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(verbatim: hit.kind)
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(verbatim: hit.title)
                    .font(.title3.weight(.semibold))
                    .tracking(Self.titleTracking)
                    .lineLimit(2)
                    .minimumScaleFactor(Self.titleMinimumScale)
                if !hit.subtitle.isEmpty {
                    Text(verbatim: hit.subtitle)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: Spacing.m)
                Color.clear
                    .frame(height: Self.actionHeight)
            }
            .frame(minHeight: Self.coverSide)
            Spacer(minLength: 0)
        }
        .foregroundStyle(.primary)
        .padding(Self.inset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(.secondarySystemBackground))
        .clipShape(.rect(cornerRadius: Self.cornerRadius, style: .continuous))
        .contentShape(.rect(cornerRadius: Self.cornerRadius, style: .continuous))
    }

    @ViewBuilder
    private var artwork: some View {
        if hit.isRound {
            ArtistImage(id: hit.coverID, size: .grid, covers: covers)
        } else {
            CoverView(id: hit.coverID, size: .grid, covers: covers)
                .clipShape(.rect(cornerRadius: Radius.artwork, style: .continuous))
        }
    }

    static let inset: CGFloat = Spacing.l
    static let actionHeight: CGFloat = 30
    static let actionPadding: CGFloat = Spacing.m + Spacing.xxs
    static let actionTouchInset: CGFloat = Spacing.s - 1
    static let actionLeading: CGFloat = inset + coverSide + gap
    private static let gap: CGFloat = Spacing.l
    private static let cornerRadius: CGFloat = Radius.artwork + inset
    private static let coverSide: CGFloat = 112
    private static let titleTracking: CGFloat = -0.3
    private static let titleMinimumScale: CGFloat = 0.85
    private static let coverShadowOpacity = 0.22
    private static let coverShadowRadius: CGFloat = 15
    private static let coverShadowX: CGFloat = 3
    private static let coverShadowY: CGFloat = 5
}
#endif
