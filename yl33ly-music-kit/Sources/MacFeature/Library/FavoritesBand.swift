#if os(macOS)
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct FavoritesBand: View {
    let session: AppModel.Session
    let favorites: FavoritesArrangement
    let isPlaceholder: Bool
    let open: () -> Void

    @Environment(\.colorScheme) private var colorScheme

    private var playback: Playback { session.playback }

    var body: some View {
        if isPlaceholder {
            band
        } else if !favorites.rows.isEmpty {
            Button(action: open) {
                band
            }
            .buttonStyle(FavoritesBandButtonStyle())
            .pointerStyle(.link)
            .accessibilityLabel(Text("Favorites"))
            .accessibilityValue(Text(verbatim: summary))
            .accessibilityAction(named: Text("Shuffle")) { PagePlayback.shuffle(trackIDs, with: playback) }
            .accessibilityAction(named: Text("Play")) { PagePlayback.play(trackIDs, with: playback) }
            .overlay(alignment: .bottomLeading) {
                shuffleButton
            }
            .symbolContextMenu {
                Button("Play", systemImage: TrackMenuIcon.play) { PagePlayback.play(trackIDs, with: playback) }
                Button("Shuffle", systemImage: "shuffle") { PagePlayback.shuffle(trackIDs, with: playback) }
                Button("Play Next", systemImage: TrackMenuIcon.playNext) { playback.playNext(trackIDs) }
                Button("Add to Up Next", systemImage: TrackMenuIcon.enqueue) { playback.enqueue(trackIDs) }
            }
        }
    }

    // MARK: Band

    private var band: some View {
        HStack(spacing: Spacing.xl) {
            FavoritesHeadline(summary: summary)
                .frame(width: Self.headlineWidth, height: Self.coverSide, alignment: .topLeading)
            CoverStrip(coverIDs: coverIDs, covers: session.covers, side: Self.coverSide)
        }
        .padding(.leading, Self.inset)
        .padding(.vertical, Self.inset)
        .background { backdrop }
        .clipShape(.rect(cornerRadius: Self.cornerRadius, style: .continuous))
        .environment(\.colorScheme, isPlaceholder ? colorScheme : .dark)
        .foregroundStyle(.primary)
        .contentShape(.rect(cornerRadius: Self.cornerRadius, style: .continuous))
    }

    private var shuffleButton: some View {
        Button {
            PagePlayback.shuffle(trackIDs, with: playback)
        } label: {
            Image(systemName: "shuffle")
                .font(.system(size: Self.shuffleGlyph, weight: .bold))
                .foregroundStyle(.white)
                .frame(width: CoverPlayButton.large, height: CoverPlayButton.large)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .pointerStyle(.link)
        .glassEffect(.regular.interactive(), in: .circle)
        .environment(\.colorScheme, .dark)
        .padding(Self.inset)
        .help(Text("Shuffle"))
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var backdrop: some View {
        if isPlaceholder {
            Color(nsColor: .quaternarySystemFill)
        } else {
            FavoritesBackdrop(glowRadius: Self.glowRadius)
        }
    }

    // MARK: Data

    private var trackIDs: [String] { favorites.rows.map(\.id) }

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
    private static let cornerRadius: CGFloat = Radius.artwork + Spacing.l
    private static let headlineWidth: CGFloat = 300
    private static let coverSide: CGFloat = 168
    private static let shuffleGlyph: CGFloat = 18
    private static let placeholderCovers = 12
    private static let glowRadius: CGFloat = 520
    private static let placeholderSummary = "24 songs · 1 hour"
}

private struct FavoritesHeadline: View {
    let summary: String

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Text("Songs You Love")
                .font(.system(size: Self.titleSize, weight: .bold))
                .tracking(Self.titleTracking)
                .lineLimit(2)
                .minimumScaleFactor(Self.titleMinimumScale)
                .accessibilityAddTraits(.isHeader)
            Text(verbatim: summary)
                .font(.callout)
                .foregroundStyle(.secondary)
                .monospacedDigit()
                .contentTransition(.numericText())
                .lineLimit(1)
        }
    }

    private static let titleSize: CGFloat = 38
    private static let titleTracking: CGFloat = -0.8
    private static let titleMinimumScale: CGFloat = 0.7
}

private struct FavoritesBandButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .brightness(configuration.isPressed ? -0.035 : 0)
    }
}
#endif
