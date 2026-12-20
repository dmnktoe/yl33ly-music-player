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
            PlaylistArtwork(coverIDs: CompilationMosaic.tiles(Array(arrangement.coverIDs.prefix(4))), covers: session.covers)
                .frame(width: PlaylistHeader.artworkSide, height: PlaylistHeader.artworkSide)
                .clipShape(.rect(cornerRadius: Radius.artwork))
                .elevation(.artwork)
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text("Smart Playlist")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text("Favorites")
                    .font(.largeTitle.weight(.bold))
                    .tracking(PlaylistHeader.titleTracking)
                    .lineLimit(2)
                    .textSelection(.enabled)
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: [
                    Formats.songCount(arrangement.rows.count),
                    Formats.totalDuration(seconds: arrangement.duration)
                ].joined(separator: " · "))
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                    .frame(minHeight: DetailHeaderInsets.metadataHeight)
                    .padding(.top, Spacing.xxs)
                let isSource = playback.isPlaying(fromAnyOrderOf: ids)
                PlayShuffleButtons(
                    emphasis: .neutral,
                    isPlaying: isSource && playback.isPlaying,
                    play: { isSource ? playback.togglePlayPause() : PagePlayback.play(ids, with: playback) },
                    shuffle: { PagePlayback.shuffle(ids, with: playback) }
                )
                .frame(width: PlaylistHeader.buttonsWidth)
                .padding(.top, Spacing.m)
            }
            Spacer(minLength: Spacing.l)
            if arrangement.artists.count >= Self.minimumArtists {
                artists
                    .frame(height: PlaylistHeader.artworkSide, alignment: .center)
            }
        }
        .foregroundStyle(.white)
        .frame(height: PlaylistHeader.artworkSide, alignment: .bottom)
        .modifier(DetailHeaderInsets())
        .frame(height: Self.height)
        .frame(maxWidth: .infinity)
        .background { FavoritesBackdrop(coverIDs: arrangement.coverIDs, covers: session.covers, marqueeSpeed: 9, marqueeOpacity: 0.4) }
        .environment(\.colorScheme, .dark)
    }

    private var artists: some View {
        VStack(alignment: .leading, spacing: Spacing.s) {
            Text("Top Artists")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            ViewThatFits(in: .horizontal) {
                ForEach([Self.artistLimit, 4, 3], id: \.self) { limit in
                    artistRow(limit: limit)
                }
            }
        }
    }

    private func artistRow(limit: Int) -> some View {
        HStack(alignment: .top, spacing: Spacing.m) {
            ForEach(arrangement.artists.prefix(limit)) { artist in
                Button {
                    pages.open(.artist(artist.id))
                } label: {
                    FavoriteArtistChip(
                        name: artist.name.isEmpty ? String(localized: "Unknown Artist") : artist.name,
                        detail: Formats.count(artist.count, one: String(localized: "song"), many: String(localized: "songs")),
                        coverID: session.content.artistCovers.coverArt(artistKey: artist.id),
                        covers: session.covers
                    )
                }
                .buttonStyle(.plain)
                .help("Show Artist")
            }
        }
        .fixedSize()
    }

    private static let height = PlaylistHeader.height
    private static let minimumArtists = 3
    private static let artistLimit = 5
}

private struct FavoriteArtistChip: View {
    let name: String
    let detail: String
    let coverID: String?
    let covers: CoverArtCache

    var body: some View {
        VStack(spacing: Spacing.xs) {
            ArtistImage(id: coverID, size: .grid, covers: covers)
                .frame(width: Self.side, height: Self.side)
                .elevation(.tile)
            VStack(spacing: 0) {
                Text(name)
                    .font(.caption.weight(.medium))
                Text(detail)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(Emphasis.secondaryOnArtwork))
            }
            .lineLimit(1)
        }
        .frame(width: Self.side + Spacing.m)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    private static let side: CGFloat = 72
}
#endif
