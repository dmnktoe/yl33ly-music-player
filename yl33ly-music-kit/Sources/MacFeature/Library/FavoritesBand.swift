#if os(macOS)
import DesignSystem
import yl33lyMusicCore
import SwiftUI
import Tokens

struct FavoritesBand: View {
    let session: AppModel.Session
    let favorites: FavoritesArrangement
    let isPlaceholder: Bool
    let open: () -> Void

    private var playback: Playback { session.playback }

    var body: some View {
        if isPlaceholder {
            band
        } else if !favorites.rows.isEmpty {
            band
                .symbolContextMenu {
                    Button("Play", systemImage: TrackMenuIcon.play) { PagePlayback.play(trackIDs, with: playback) }
                    Button("Shuffle", systemImage: "shuffle") { PagePlayback.shuffle(trackIDs, with: playback) }
                    Button("Play Next", systemImage: TrackMenuIcon.playNext) { playback.playNext(trackIDs) }
                    Button("Add to Up Next", systemImage: TrackMenuIcon.enqueue) { playback.enqueue(trackIDs) }
                }
        }
    }

    private var band: some View {
        CascadeBand(
            title: String(localized: "Songs You Love"), summary: summary, covers: session.covers,
            coverIDs: favorites.coverIDs, tint: Palette.favorite, control: .shuffle,
            accessibilityLabel: Text("Favorites"), isPlaceholder: isPlaceholder, open: open,
            play: { PagePlayback.play(trackIDs, with: playback) },
            shuffle: { PagePlayback.shuffle(trackIDs, with: playback) }
        )
    }

    private var trackIDs: [String] { favorites.rows.map(\.id) }

    private var summary: String {
        guard !isPlaceholder else { return Self.placeholderSummary }
        return [
            Formats.count(favorites.rows.count, one: String(localized: "song"), many: String(localized: "songs")),
            Formats.totalDuration(seconds: favorites.duration)
        ].joined(separator: " · ")
    }

    private static let placeholderSummary = "24 songs · 1 hour"
}
#endif
