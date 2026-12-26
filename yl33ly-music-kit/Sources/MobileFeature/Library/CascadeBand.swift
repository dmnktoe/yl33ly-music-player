#if os(iOS)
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
    let route: MobileRoute
    let isPlaceholder: Bool
    let isCompact: Bool
    let margin: CGFloat
    let play: () -> Void
    let shuffle: () -> Void

    var body: some View {
        if isPlaceholder {
            band
        } else {
            NavigationLink(value: route) {
                band
            }
            .buttonStyle(CascadePressStyle())
            .accessibilityLabel(accessibilityLabel)
            .accessibilityValue(Text(verbatim: summary))
            .accessibilityAction(named: Text("Shuffle"), shuffle)
            .accessibilityAction(named: Text("Play"), play)
            .overlay(alignment: isCompact ? .topTrailing : .bottomLeading) {
                controlButton
            }
            .contextMenu {
                Button("Play", systemImage: "play", action: play)
                Button("Shuffle", systemImage: "shuffle", action: shuffle)
            }
        }
    }

    // MARK: Band

    private var band: some View {
        Group {
            if isCompact {
                VStack(alignment: .leading, spacing: artwork == .cascade ? Self.inset : Spacing.xxl) {
                    CascadeHeadline(eyebrow: eyebrow, title: title, summary: summary)
                        .padding(.trailing, CoverPlayButton.large + Spacing.m)
                        .padding(.top, artwork == .cascade ? -Self.titleLeading : 0)
                        .frame(minHeight: CoverPlayButton.large)
                    ViewThatFits(in: .horizontal) {
                        cascade(side: Self.compactCover)
                        cascade(side: Self.narrowCover)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.vertical, Self.inset)
            } else {
                HStack(spacing: Spacing.xl) {
                    CascadeHeadline(eyebrow: eyebrow, title: title, summary: summary)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        .padding(.vertical, Self.inset)
                    cascade(side: Self.regularCover)
                }
                .frame(height: Self.regularHeight)
            }
        }
        .padding(.horizontal, margin)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { wall }
        .modifier(TintBand(tint: tint))
    }

    @ViewBuilder
    private func cascade(side: CGFloat) -> some View {
        switch artwork {
        case .cascade:
            PressableCascade(coverIDs: shownCoverIDs, covers: covers, side: side)
                .opacity(isPlaceholder ? Self.placeholderOpacity : 1)
        case .wall:
            Color.clear.frame(height: isCompact ? Self.compactWall : side)
        }
    }

    @ViewBuilder
    private var wall: some View {
        if artwork == .wall, !isPlaceholder {
            FadedCoverWall(
                coverIDs: coverIDs, covers: covers, tint: tint, columns: isCompact ? Self.wallColumns : Self.wallColumnsRegular,
                from: isCompact ? Self.wallStart : .leading, to: isCompact ? .bottomTrailing : .trailing
            )
        }
    }

    private var controlButton: some View {
        Button(action: isPlayControl ? play : shuffle) {
            BandControlLabel { controlIcon }
                .padding(.horizontal, margin)
                .padding(.vertical, Self.inset)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var controlIcon: some View {
        switch control {
        case .shuffle: Image(systemName: "shuffle")
        case .play(let isPlaying): PlayPauseIcon(isPlaying: isPlaying)
        }
    }

    private var isPlayControl: Bool {
        if case .play = control { return true }
        return false
    }

    private var shownCoverIDs: [String?] {
        isPlaceholder ? Array(repeating: nil, count: Self.coverCount) : Array(coverIDs.prefix(Self.coverCount))
    }

    static let inset: CGFloat = Spacing.l + Spacing.xs
    private static let titleLeading: CGFloat = Spacing.s
    private static let wallColumns: CGFloat = 3.5
    private static let wallStart = UnitPoint(x: 0.25, y: 0.2)
    private static let wallColumnsRegular: CGFloat = 5.5
    private static let coverCount = 5
    private static let compactCover: CGFloat = 150
    private static let narrowCover: CGFloat = 132
    private static let compactWall: CGFloat = 200
    private static let regularCover: CGFloat = 264
    private static let regularHeight: CGFloat = 336
    private static let placeholderOpacity = 0.4
}

// MARK: - Control

struct BandControlLabel<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .font(.system(size: glyph, weight: .bold))
            .foregroundStyle(.primary)
            .frame(width: CoverPlayButton.large, height: CoverPlayButton.large)
            .glassEffect(.regular.interactive(), in: .circle)
    }

    private var glyph: CGFloat { 18 }
}

// MARK: - Headline

struct CascadeHeadline: View {
    var eyebrow: String?
    let title: String
    var summary: String?
    var alignment = HorizontalAlignment.leading

    var body: some View {
        VStack(alignment: alignment, spacing: Spacing.xs) {
            if let eyebrow {
                Text(verbatim: eyebrow)
                    .font(CardFont.title)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Text(verbatim: title)
                .font(.title.weight(.bold))
                .tracking(Self.titleTracking)
                .lineLimit(2)
                .minimumScaleFactor(Self.titleMinimumScale)
                .accessibilityAddTraits(.isHeader)
            if let summary {
                Text(verbatim: summary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .lineLimit(1)
            }
        }
        .multilineTextAlignment(alignment == .center ? .center : .leading)
    }

    private static let titleTracking: CGFloat = -0.5
    private static let titleMinimumScale: CGFloat = 0.8
}

// MARK: - Cascade

private struct PressableCascade: View {
    let coverIDs: [String?]
    let covers: CoverArtCache
    let side: CGFloat

    @Environment(\.isCascadePressed) private var isPressed

    var body: some View {
        CoverCascade(coverIDs: coverIDs, covers: covers, side: side, isSpread: isPressed)
    }
}

private struct CascadePressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .environment(\.isCascadePressed, configuration.isPressed)
    }
}

extension EnvironmentValues {
    @Entry fileprivate var isCascadePressed = false
}
#endif
