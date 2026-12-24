#if os(iOS)
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct MadeForYouScreen: View {
    let session: AppModel.Session

    @Environment(AppModel.self) private var app
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass

    private var playlists: PlaylistsModel { session.playlists }

    var body: some View {
        ScrollView {
            TimelineView(.everyMinute) { context in
                LazyVGrid(columns: GridColumns.items(columnCount, spacing: Spacing.m), spacing: Spacing.m) {
                    ForEach(MixShelf.arrange(playlists.all, chosen: playlists.shelfChoices, at: context.date)) { entry in
                        MixShelfCard(entry: entry, covers: covers(of: entry), session: session, now: context.date)
                    }
                }
            }
            .padding(.horizontal, Spacing.l)
            .padding(.vertical, Spacing.s)
        }
        .refreshable { await app.refreshAndWait() }
        .navigationTitle("Made for You")
        .overlay {
            if !playlists.hasShelfEntries {
                ContentUnavailableView("No Playlists", systemImage: "wand.and.stars")
            }
        }
    }

    private var columnCount: Int { sizeClass == .regular || verticalSizeClass == .compact ? 4 : 2 }

    private func covers(of entry: MixShelfEntry) -> [String] {
        guard entry.playlist.mix == nil else { return [] }
        return PlaylistArtwork.coverIDs(of: session.content.rows(for: playlists.tracks(of: entry.id)))
    }
}
#endif
