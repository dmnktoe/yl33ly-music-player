#if os(macOS)
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct FavoritesView: View {
    let session: AppModel.Session
    let pages: LibraryPageStack

    @State private var arrangement: FavoritesArrangement
    @State private var arrangedRevision: Int

    init(session: AppModel.Session, pages: LibraryPageStack) {
        self.session = session
        self.pages = pages
        _arrangement = State(initialValue: FavoritesArrangement.make(session.content.tracks, order: .dateStarred))
        _arrangedRevision = State(initialValue: session.content.revision)
    }
    @State private var sort: TrackSort?
    @AppStorage(SettingsKey.showPlaylistHeader, store: AppProfile.defaults) private var showsHeader = true

    private var playback: Playback { session.playback }
    private var ids: [String] { arrangement.rows.map(\.id) }

    var body: some View {
        VStack(spacing: 0) {
            if !arrangement.rows.isEmpty {
                banner
                    .collapsible(isShown: showsHeader, height: Self.height)
            }
            NumberedTrackList(trackIDs: ids, session: session, sort: $sort, editing: nil) {
                ContentUnavailableView(
                    SmartList.favorites.title, systemImage: SmartList.favorites.systemImage,
                    description: Text(SmartList.favorites.emptyDescription)
                )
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

    // MARK: - Banner

    private var banner: some View {
        HStack(alignment: .bottom, spacing: Spacing.xxl) {
            FavoritesFan(cards: fanCards, covers: session.covers, side: Self.fanSide) { index in
                play(from: arrangement.leaders[index])
            }
            .frame(width: PlaylistHeader.artworkSide, height: PlaylistHeader.artworkSide, alignment: .bottom)
            VStack(alignment: .leading, spacing: Spacing.xs) {
                FavoritesHeadline(
                    summary: [
                        Formats.songCount(arrangement.rows.count),
                        Formats.totalDuration(seconds: arrangement.duration)
                    ].joined(separator: " · "),
                    count: arrangement.rows.count
                )
                let isSource = playback.isPlaying(fromAnyOrderOf: ids)
                PlayShuffleButtons(
                    emphasis: .tinted(Palette.favorite),
                    isPlaying: isSource && playback.isPlaying,
                    play: { isSource ? playback.togglePlayPause() : PagePlayback.play(ids, with: playback) },
                    shuffle: { PagePlayback.shuffle(ids, with: playback) }
                )
                .frame(width: PlaylistHeader.buttonsWidth)
                .padding(.top, Spacing.m)
            }
            .layoutPriority(1)
            Spacer(minLength: Spacing.l)
            TopArtistsPanel(
                entries: arrangement.artists.map { artist in
                    TopArtistsPanel.Entry(
                        id: artist.id, name: artist.name,
                        detail: Formats.count(artist.count, one: String(localized: "song"), many: String(localized: "songs"))
                    )
                },
                session: session
            ) { pages.open(.artist($0)) }
            .frame(maxHeight: .infinity, alignment: .center)
        }
        .modifier(DetailHeaderInsets())
        .frame(height: Self.height)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background { FavoritesBackdrop(glowCenter: .bottomLeading) }
        .environment(\.colorScheme, .dark)
    }

    private var fanCards: [FavoritesFan.Card] {
        arrangement.leaders.prefix(Self.fanCount).map { row in
            FavoritesFan.Card(id: row.id, coverID: row.coverArt, label: "\(row.title) – \(row.artist)")
        }
    }

    private func play(from row: TrackRow) {
        guard let index = ids.firstIndex(of: row.id) else { return }
        playback.setShuffled(false)
        playback.play(trackIDs: ids, startAt: index)
    }

    private static let height = PlaylistHeader.height
    private static let fanCount = 3
    private static let fanSide = PlaylistHeader.artworkSide / CoverFanMetric.width(count: fanCount, side: 1)
}
#endif
