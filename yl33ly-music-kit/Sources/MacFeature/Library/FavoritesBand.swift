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

    @State private var isHovered = false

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
            .onHover { isHovered = $0 }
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
            VStack(alignment: .leading, spacing: 0) {
                Text("Songs You Love")
                    .font(.system(size: Self.titleSize, weight: .bold))
                    .tracking(Self.titleTracking)
                    .lineLimit(2)
                    .minimumScaleFactor(Self.titleMinimumScale)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 0)
                Text(verbatim: summary)
                    .font(.callout)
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
            ViewThatFits(in: .horizontal) {
                cascade
                    .padding(.trailing, Self.inset)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                Color.clear
                    .overlay(alignment: .leading) { cascade }
            }
        }
        .padding(.leading, Self.inset)
        .frame(height: Self.height)
        .clipShape(.rect(cornerRadius: Self.cornerRadius, style: .continuous))
        .modifier(TintGlassCard(tint: Palette.favorite, cornerRadius: Self.cornerRadius))
    }

    private var cascade: some View {
        CoverCascade(coverIDs: coverIDs, covers: session.covers, side: Self.coverSide, isSpread: isHovered)
        .opacity(isPlaceholder ? Self.placeholderOpacity : 1)
    }

    private var shuffleButton: some View {
        Button {
            PagePlayback.shuffle(trackIDs, with: playback)
        } label: {
            Image(systemName: "shuffle")
                .font(.system(size: Self.shuffleGlyph, weight: .bold))
                .foregroundStyle(.primary)
                .frame(width: CoverPlayButton.large, height: CoverPlayButton.large)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .pointerStyle(.link)
        .glassEffect(.regular.interactive(), in: .circle)
        .padding(Self.inset)
        .help(Text("Shuffle"))
        .accessibilityHidden(true)
    }

    // MARK: Data

    private var trackIDs: [String] { favorites.rows.map(\.id) }

    private var coverIDs: [String?] {
        isPlaceholder ? Array(repeating: nil, count: Self.coverCount) : Array(favorites.coverIDs.prefix(Self.coverCount))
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
    private static let headlineWidth: CGFloat = 480
    private static let titleSize: CGFloat = 38
    private static let titleTracking: CGFloat = -1.2
    private static let titleMinimumScale: CGFloat = 0.6
    private static let height: CGFloat = 288
    private static let coverSide: CGFloat = 224
    private static let coverCount = 5
    private static let shuffleGlyph: CGFloat = 18
    private static let placeholderOpacity = 0.4
    private static let placeholderSummary = "24 songs · 1 hour"
}

private struct FavoritesBandButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .brightness(configuration.isPressed ? -0.035 : 0)
    }
}
#endif
