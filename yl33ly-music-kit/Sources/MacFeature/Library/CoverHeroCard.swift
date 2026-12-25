#if os(macOS)
import DesignSystem
import LibraryStore
import SwiftUI
import Tokens

struct CoverHeroCard: View {
    let eyebrow: String
    let title: String
    let subtitle: String
    let coverID: String?
    var isRound = false
    var mosaicIDs: [String] = []
    let covers: CoverArtCache
    var openTitle: (() -> Void)?
    var openSubtitle: (() -> Void)?

    var isGlass = false
    var isPlaying = false
    var play: (() -> Void)?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if isGlass {
            content
                .modifier(CoverGlassCard(coverID: coverID, covers: covers, cornerRadius: Self.cornerRadius))
                .accessibilityElement(children: .contain)
        } else {
            content
                .background(Color(nsColor: .quaternarySystemFill))
                .clipShape(.rect(cornerRadius: Self.cornerRadius, style: .continuous))
                .contentShape(.rect(cornerRadius: Self.cornerRadius, style: .continuous))
                .accessibilityElement(children: .contain)
        }
    }

    private var content: some View {
        HStack(spacing: Spacing.xl) {
            artwork
                .frame(width: Self.coverSide, height: Self.coverSide)
                .shadow(
                    color: .black.opacity(Self.coverShadowOpacity), radius: Self.coverShadowRadius,
                    x: Self.coverShadowX, y: Self.coverShadowY
                )
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(verbatim: eyebrow)
                    .font(.callout.weight(.semibold))
                    .foregroundStyle(.secondary)
                link(title, open: openTitle)
                    .font(isGlass ? .system(size: Self.glassTitle, weight: .bold) : .largeTitle.weight(.semibold))
                    .tracking(Self.titleTracking)
                    .lineLimit(2)
                if !subtitle.isEmpty {
                    link(subtitle, open: openSubtitle)
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                if let play, !isGlass {
                    playButton(action: play)
                        .padding(.top, Spacing.m)
                }
            }
            Spacer(minLength: 0)
            if let play, isGlass {
                GlassPlayButton(
                    isPlaying: isPlaying, label: isPlaying ? Text("Pause \(title)") : Text("Play \(title)"),
                    diameter: Self.glassPlay, action: play
                )
                .padding(.trailing, Spacing.l)
            }
        }
        .padding(isGlass ? Self.glassInset : Self.inset)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func playButton(action: @escaping () -> Void) -> some View {
        Button(action: action) {
            PlayPauseLabel(isPlaying: isPlaying)
                .labelStyle(HeroPlayLabelStyle())
                .font(.body.weight(.semibold))
                .foregroundStyle(Palette.onAccent)
                .padding(.leading, Self.playLeading)
                .padding(.trailing, Self.playTrailing)
                .frame(height: Self.playHeight)
                .background(Palette.accent, in: .capsule)
                .animation(reduceMotion ? nil : Motion.standard, value: isPlaying)
                .contentShape(.capsule)
        }
        .buttonStyle(HeroPlayButtonStyle())
        .pointerStyle(.link)
        .accessibilityLabel(isPlaying ? Text("Pause \(title)") : Text("Play \(title)"))
        .help(isPlaying ? Text("Pause \(title)") : Text("Play \(title)"))
    }

    @ViewBuilder
    private func link(_ text: String, open: (() -> Void)?) -> some View {
        if let open {
            Button(action: open) {
                Text(verbatim: text)
                    .multilineTextAlignment(.leading)
            }
            .buttonStyle(.plainLink)
        } else {
            Text(verbatim: text)
        }
    }

    @ViewBuilder
    private var artwork: some View {
        if isRound {
            ArtistImage(id: coverID, size: .grid, covers: covers)
        } else if !mosaicIDs.isEmpty {
            PlaylistArtwork(coverIDs: mosaicIDs, covers: covers)
                .clipShape(.rect(cornerRadius: Radius.artwork, style: .continuous))
        } else {
            CoverView(id: coverID, size: .grid, covers: covers)
                .clipShape(.rect(cornerRadius: Radius.artwork, style: .continuous))
        }
    }

    private static let inset: CGFloat = Spacing.l
    private static let glassInset: CGFloat = inset - CoverGlassCard.rim
    private static let cornerRadius: CGFloat = Radius.artwork + inset
    private static let coverSide: CGFloat = 148
    private static let playHeight: CGFloat = 32
    private static let playLeading: CGFloat = Spacing.m
    private static let playTrailing: CGFloat = Spacing.l
    private static let glassTitle: CGFloat = 38
    private static let glassPlay: CGFloat = 60
    private static let titleTracking: CGFloat = -0.4
    private static let coverShadowOpacity = 0.22
    private static let coverShadowRadius: CGFloat = 15
    private static let coverShadowX: CGFloat = 3
    private static let coverShadowY: CGFloat = 5
}

private struct HeroPlayLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: Spacing.xs) {
            configuration.icon
            configuration.title
        }
    }
}

private struct HeroPlayButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .opacity(configuration.isPressed ? Self.pressedOpacity : 1)
    }

    private static let pressedOpacity = 0.7
}
#endif
