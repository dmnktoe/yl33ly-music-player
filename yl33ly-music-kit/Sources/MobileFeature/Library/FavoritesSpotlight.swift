#if os(iOS)
import DesignSystem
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
        if isPlaceholder || !favorites.rows.isEmpty {
            CascadeBand(
                title: String(localized: "Songs You Love"), summary: summary, covers: session.covers,
                coverIDs: favorites.coverIDs, tint: Palette.favorite, control: .shuffle,
                accessibilityLabel: Text("Favorites"), route: .smartList(.favorites),
                isPlaceholder: isPlaceholder, isCompact: isCompact, margin: margin,
                play: { session.playback.playInOrder(trackIDs) },
                shuffle: { session.playback.playShuffled(trackIDs) }
            )
        }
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
