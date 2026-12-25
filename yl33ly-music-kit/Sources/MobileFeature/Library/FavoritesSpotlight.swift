#if os(iOS)
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct FavoritesSpotlight: View {
    let session: AppModel.Session
    let favorites: FavoritesArrangement
    let isPlaceholder: Bool
    let isCompact: Bool
    let margin: CGFloat

    var body: some View {
        if isPlaceholder {
            band
        } else if !favorites.rows.isEmpty {
            NavigationLink(value: MobileRoute.smartList(.favorites)) {
                band
            }
            .buttonStyle(SpotlightPressStyle())
            .accessibilityLabel(Text("Favorites"))
            .accessibilityValue(Text(verbatim: summary))
            .accessibilityAction(named: Text("Shuffle")) { shuffle() }
            .accessibilityAction(named: Text("Play")) { session.playback.playInOrder(trackIDs) }
            .overlay(alignment: isCompact ? .topTrailing : .bottomLeading) {
                shuffleButton
            }
            .contextMenu {
                Button("Play", systemImage: "play") { session.playback.playInOrder(trackIDs) }
                Button("Shuffle", systemImage: "shuffle") { shuffle() }
            }
        }
    }

    // MARK: Band

    private var band: some View {
        Group {
            if isCompact {
                VStack(alignment: .leading, spacing: Spacing.xxl) {
                    FavoritesHeadline(summary: summary, font: .title)
                        .padding(.trailing, CoverPlayButton.large + Spacing.m)
                        .frame(minHeight: CoverPlayButton.large)
                    cascade(side: Self.compactCover)
                        .frame(maxWidth: .infinity)
                }
                .padding(.vertical, Self.inset)
            } else {
                HStack(spacing: Spacing.xl) {
                    FavoritesHeadline(summary: summary, font: .title)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                        .padding(.vertical, Self.inset)
                    cascade(side: Self.regularCover)
                }
                .frame(height: Self.regularHeight)
            }
        }
        .padding(.horizontal, Self.inset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(TintGlassCard(tint: Palette.favorite, cornerRadius: Self.cornerRadius))
        .padding(.horizontal, margin)
    }

    private func cascade(side: CGFloat) -> some View {
        SpotlightCascade(coverIDs: coverIDs, covers: session.covers, side: side)
            .opacity(isPlaceholder ? Self.placeholderOpacity : 1)
    }

    private var shuffleButton: some View {
        Button { shuffle() } label: {
            Image(systemName: "shuffle")
                .font(.system(size: Self.shuffleGlyph, weight: .bold))
                .foregroundStyle(.primary)
                .frame(width: CoverPlayButton.large, height: CoverPlayButton.large)
                .glassEffect(.regular.interactive(), in: .circle)
                .padding(Self.inset)
                .padding(.horizontal, margin)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHidden(true)
    }

    // MARK: Data

    private var trackIDs: [String] { favorites.rows.map(\.id) }

    private var coverIDs: [String?] {
        isPlaceholder ? Array(repeating: nil, count: Self.coverCount) : Array(favorites.coverIDs.prefix(Self.coverCount))
    }

    private func shuffle() {
        session.playback.playShuffled(trackIDs)
    }

    private var summary: String {
        guard !isPlaceholder else { return Self.placeholderSummary }
        return [
            Formats.count(favorites.rows.count, one: String(localized: "song"), many: String(localized: "songs")),
            Formats.totalDuration(seconds: favorites.duration)
        ].joined(separator: " · ")
    }

    private static let inset: CGFloat = Spacing.l + Spacing.xs
    private static let cornerRadius: CGFloat = 32
    private static let coverCount = 5
    private static let shuffleGlyph: CGFloat = 18
    private static let compactCover: CGFloat = 176
    private static let regularCover: CGFloat = 224
    private static let regularHeight: CGFloat = 288
    private static let placeholderOpacity = 0.4
    private static let placeholderSummary = "24 songs · 1 hour"
}

// MARK: - Headline

struct FavoritesHeadline: View {
    let summary: String
    var font = Font.title
    var alignment = HorizontalAlignment.leading

    var body: some View {
        VStack(alignment: alignment, spacing: Spacing.xs) {
            Text("Songs You Love")
                .font(font.weight(.bold))
                .tracking(Self.titleTracking)
                .lineLimit(2)
                .minimumScaleFactor(Self.titleMinimumScale)
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: summary)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .contentTransition(.numericText())
                .lineLimit(1)
        }
        .multilineTextAlignment(alignment == .center ? .center : .leading)
    }

    private static let titleTracking: CGFloat = -0.5
    private static let titleMinimumScale: CGFloat = 0.8
}

// MARK: - Cascade

private struct SpotlightCascade: View {
    let coverIDs: [String?]
    let covers: CoverArtCache
    let side: CGFloat

    @Environment(\.isSpotlightPressed) private var isPressed

    var body: some View {
        CoverCascade(coverIDs: coverIDs, covers: covers, side: side, isSpread: isPressed)
    }
}

private struct SpotlightPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .environment(\.isSpotlightPressed, configuration.isPressed)
    }
}

extension EnvironmentValues {
    @Entry fileprivate var isSpotlightPressed = false
}
#endif
