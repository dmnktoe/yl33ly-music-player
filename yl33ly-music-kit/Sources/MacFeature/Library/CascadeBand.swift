#if os(macOS)
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct CascadeBand: View {
    enum Control {
        case shuffle
        case play(isPlaying: Bool)
    }

    enum Artwork {
        case cascade
        case wall
    }

    var eyebrow: String?
    let title: String
    let summary: String
    let covers: CoverArtCache
    let coverIDs: [String]
    let tint: Color
    var artwork = Artwork.cascade
    let control: Control
    let accessibilityLabel: Text
    let isPlaceholder: Bool
    let open: () -> Void
    let play: () -> Void
    let shuffle: () -> Void

    @State private var isHovered = false

    var body: some View {
        card
            .padding(.horizontal, -PageHeadline.pageInset)
    }

    @ViewBuilder
    private var card: some View {
        if isPlaceholder {
            band
        } else {
            Button(action: open) {
                band
            }
            .buttonStyle(CascadeBandButtonStyle())
            .pointerStyle(.link)
            .accessibilityLabel(accessibilityLabel)
            .accessibilityValue(Text(verbatim: summary))
            .accessibilityAction(named: Text("Shuffle"), shuffle)
            .accessibilityAction(named: Text("Play"), play)
            .overlay(alignment: .bottomLeading) {
                controlButton
            }
            .onHover { isHovered = $0 }
        }
    }

    // MARK: Band

    private var band: some View {
        HStack(spacing: Spacing.xl) {
            VStack(alignment: .leading, spacing: 0) {
                BandHeadline(eyebrow: eyebrow, title: title)
                Spacer(minLength: 0)
                Text(verbatim: summary)
                    .font(CardFont.detail)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .frame(height: CoverPlayButton.large)
                    .padding(.leading, CoverPlayButton.large + Spacing.m)
            }
            .frame(maxWidth: Self.headlineWidth, alignment: .leading)
            .padding(.vertical, Self.inset)
            .layoutPriority(1)
            switch artwork {
            case .cascade:
                ViewThatFits(in: .horizontal) {
                    cascade
                        .padding(.trailing, PageHeadline.pageInset)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                    Color.clear
                        .overlay(alignment: .leading) { cascade }
                }
            case .wall:
                Spacer(minLength: 0)
            }
        }
        .padding(.leading, PageHeadline.pageInset)
        .frame(height: Self.height)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            if artwork == .wall, !isPlaceholder {
                FadedCoverWall(
                    coverIDs: coverIDs, covers: covers, tint: tint, columns: Self.wallColumns, from: .leading, to: .trailing
                )
            }
        }
        .modifier(TintBand(tint: tint))
    }

    private var cascade: some View {
        CoverCascade(coverIDs: shownCoverIDs, covers: covers, side: Self.coverSide, isSpread: isHovered)
        .opacity(isPlaceholder ? Self.placeholderOpacity : 1)
    }

    private var controlButton: some View {
        Group {
            switch control {
            case .shuffle: roundButton(Text("Shuffle"), action: shuffle) { Image(systemName: "shuffle") }
            case .play(let isPlaying):
                roundButton(isPlaying ? Text("Pause") : Text("Play"), action: play) { PlayPauseIcon(isPlaying: isPlaying) }
            }
        }
        .padding(.horizontal, PageHeadline.pageInset)
        .padding(.vertical, Self.inset)
        .accessibilityHidden(true)
    }

    private func roundButton(_ label: Text, action: @escaping () -> Void, @ViewBuilder icon: () -> some View) -> some View {
        Button(action: action) {
            BandControlLabel(content: icon)
        }
        .buttonStyle(.plain)
        .pointerStyle(.link)
        .help(label)
    }

    private var shownCoverIDs: [String?] {
        isPlaceholder ? Array(repeating: nil, count: Self.coverCount) : Array(coverIDs.prefix(Self.coverCount))
    }

    static let inset: CGFloat = Spacing.xxl
    private static let headlineWidth: CGFloat = 480
    private static let height: CGFloat = 336
    private static let coverSide: CGFloat = 264
    private static let wallColumns: CGFloat = 6.5
    private static let coverCount = 5
    private static let placeholderOpacity = 0.4
}

private struct CascadeBandButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .brightness(configuration.isPressed ? -0.035 : 0)
    }
}

struct BandHeadline: View {
    var eyebrow: String?
    let title: String

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            if let eyebrow {
                Text(verbatim: eyebrow)
                    .font(CardFont.title)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Text(verbatim: title)
                .font(Self.titleFont)
                .tracking(Self.titleTracking)
                .lineLimit(2)
                .minimumScaleFactor(Self.titleMinimumScale)
                .accessibilityAddTraits(.isHeader)
        }
    }

    static let titleFont = Font.system(size: 38, weight: .bold)
    static let titleTracking: CGFloat = -1.2
    private static let titleMinimumScale: CGFloat = 0.6
}

struct BandControlLabel<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .font(.system(size: glyph, weight: .bold))
            .foregroundStyle(.primary)
            .frame(width: CoverPlayButton.large, height: CoverPlayButton.large)
            .contentShape(.circle)
            .glassEffect(.regular.interactive(), in: .circle)
    }

    private var glyph: CGFloat { 18 }
}
#endif
