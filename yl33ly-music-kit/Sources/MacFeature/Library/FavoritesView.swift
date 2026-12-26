#if os(macOS)
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct FavoritesView: View {
    let session: AppModel.Session

    @State private var arrangement: FavoritesArrangement
    @State private var arrangedRevision: Int

    init(session: AppModel.Session) {
        self.session = session
        _arrangement = State(initialValue: FavoritesArrangement.make(session.content.tracks, order: .dateStarred))
        _arrangedRevision = State(initialValue: session.content.revision)
    }
    @State private var sort: TrackSort?
    @AppStorage(SettingsKey.showPlaylistHeader, store: AppProfile.defaults) private var showsHeader = true

    private var ids: [String] { arrangement.rows.map(\.id) }

    var body: some View {
        VStack(spacing: 0) {
            if !arrangement.rows.isEmpty {
                PlaylistHeader(
                    title: SmartList.favorites.title, trackIDs: ids, session: session, accent: Palette.favorite
                )
                    .collapsible(isShown: showsHeader, height: HeaderMetrics.height)
            }
            NumberedTrackList(trackIDs: ids, session: session, sort: $sort, editing: nil) {
                ContentUnavailableView(
                    SmartList.favorites.title, systemImage: SmartList.favorites.systemImage,
                    description: Text(SmartList.favorites.emptyDescription)
                )
                    .symbolDrawing()
            }
        }
        .environment(\.offersPlaylistHeader, true)
        .animation(CollapsibleHeader.motion, value: showsHeader)
        .task(id: session.content.revision) {
            let revision = session.content.revision
            guard arrangedRevision != revision else { return }
            let arranged = await FavoritesArrangement.arrange(session.content.tracks, order: .dateStarred)
            guard !Task.isCancelled, session.content.revision == revision else { return }
            arrangement = arranged
            arrangedRevision = revision
        }
    }
}
#endif
