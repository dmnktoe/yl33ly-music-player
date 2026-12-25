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

    @Environment(\.colorScheme) private var colorScheme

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
            .overlay(alignment: .topTrailing) {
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
        VStack(alignment: .leading, spacing: Spacing.xl) {
            FavoritesHeadline(summary: summary, font: .largeTitle)
                .padding(.trailing, margin + CoverPlayButton.large + Spacing.m)
                .frame(minHeight: CoverPlayButton.large)
            SpotlightStrip(coverIDs: coverIDs, covers: session.covers, side: isCompact ? Self.compactCover : Self.regularCover)
        }
        .padding(.leading, margin)
        .padding(.vertical, Self.inset)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { backdrop }
        .environment(\.colorScheme, isPlaceholder ? colorScheme : .dark)
        .foregroundStyle(.primary)
        .contentShape(.rect)
    }

    private var shuffleButton: some View {
        Button { shuffle() } label: {
            Image(systemName: "shuffle")
                .font(.system(size: Self.shuffleGlyph, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: CoverPlayButton.large, height: CoverPlayButton.large)
                .glassEffect(.regular.interactive(), in: .circle)
                .environment(\.colorScheme, .dark)
                .padding(.trailing, margin)
                .padding(.top, Self.inset)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var backdrop: some View {
        if isPlaceholder {
            Color(.secondarySystemBackground)
        } else {
            FavoritesBackdrop(glowRadius: Self.glowRadius)
        }
    }

    // MARK: Data

    private var trackIDs: [String] { favorites.rows.map(\.id) }

    private func shuffle() {
        session.playback.playShuffled(trackIDs)
    }

    private var coverIDs: [String?] {
        isPlaceholder ? Array(repeating: nil, count: Self.placeholderCovers) : favorites.coverIDs
    }

    private var summary: String {
        guard !isPlaceholder else { return Self.placeholderSummary }
        return [
            Formats.count(favorites.rows.count, one: String(localized: "song"), many: String(localized: "songs")),
            Formats.totalDuration(seconds: favorites.duration)
        ].joined(separator: " · ")
    }

    private static let inset: CGFloat = Spacing.xxl
    private static let shuffleGlyph: CGFloat = 18
    private static let compactCover: CGFloat = 132
    private static let regularCover: CGFloat = 168
    private static let placeholderCovers = 12
    private static let glowRadius: CGFloat = 420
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

// MARK: - Covers

private struct SpotlightStrip: View {
    let coverIDs: [String?]
    let covers: CoverArtCache
    let side: CGFloat

    @Environment(\.isSpotlightPressed) private var isPressed

    var body: some View {
        CoverStrip(coverIDs: coverIDs, covers: covers, side: side)
            .opacity(isPressed ? Self.pressedOpacity : 1)
            .animation(Motion.quick, value: isPressed)
    }

    private static let pressedOpacity = 0.8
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
