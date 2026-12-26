#if os(macOS)
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

@Observable
final class HomeArrangement {
    private(set) var recent: [AlbumRow] = []
    private(set) var played: [AlbumRow] = []
    private(set) var artistCount = 0
    private(set) var favorites = FavoritesArrangement()
    private(set) var decades: [Decade] = []
    private(set) var spotlight: [SpotlightArtist] = []
    private(set) var randomTrackIDs: [String] = []
    private var arrangedRevision: Int?
    private var arrangedDay: Date?

    var isArranged: Bool { arrangedRevision != nil }

    func updatePlayed(from content: LibraryContent, playback: Playback) async {
        let arranged = await HomeShelves.recentlyPlayed(
            tracks: content.tracks, albums: content.albums, since: content.historyStart, resuming: playback.resumePoint
        )
        guard !Task.isCancelled else { return }
        played = arranged
    }

    func update(from content: LibraryContent, playback: Playback) async {
        guard content.isLoaded else { return }
        let revision = content.revision
        let today = Calendar.current.startOfDay(for: Date())
        guard revision != arrangedRevision || today != arrangedDay else { return }
        let added = await HomeShelves.recentlyAdded(content.albums)
        let recentlyPlayed = await HomeShelves.recentlyPlayed(
            tracks: content.tracks, albums: content.albums, since: content.historyStart, resuming: playback.resumePoint
        )
        let starred = await FavoritesArrangement.arrange(content.tracks, order: .dateStarred)
        let byDecade = await Decade.arrange(content.tracks)
        let artists = await SpotlightArtist.pick(from: content.tracks)
        guard !Task.isCancelled, revision == content.revision else { return }
        recent = added
        played = recentlyPlayed
        favorites = starred
        decades = byDecade
        spotlight = artists
        artistCount = content.browser.artists(genre: nil).count
        randomTrackIDs = Self.randomSongs(keeping: randomTrackIDs, in: content)
        arrangedRevision = revision
        arrangedDay = today
    }

    private static func randomSongs(keeping current: [String], in content: LibraryContent) -> [String] {
        var ids = content.rows(for: current).map(\.id)
        let remaining = min(randomLimit, content.tracks.count) - ids.count
        guard remaining > 0 else { return ids }
        let existing = Set(ids)
        ids += content.tracks.lazy.map(\.id).filter { !existing.contains($0) }.shuffled().prefix(remaining)
        return ids
    }

    private static let randomLimit = 18
}

struct HomeView: View {
    let session: AppModel.Session
    let smartLists: SmartLists
    let pages: LibraryPageStack

    @Environment(AppModel.self) private var app
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.openURL) private var openURL
    @AppStorage(SettingsKey.usesListenBrainz, store: AppProfile.defaults) private var usesListenBrainz = false
    @AppStorage(SettingsKey.showsArtistSuggestions, store: AppProfile.defaults) private var showsArtistSuggestions = true
    @AppStorage(SettingsKey.showsNewReleases, store: AppProfile.defaults) private var showsNewReleases = false
    @AppStorage(SettingsKey.usesMusicBrainz, store: AppProfile.defaults) private var usesMusicBrainz = true
    @AppStorage(SettingsKey.homeSections, store: AppProfile.defaults) private var homeLayout = HomeLayout.standard
    @State private var isEditingSections = false
    let home: HomeArrangement
    let layout: MainWindowLayout

    private var content: LibraryContent { session.content }
    private var playlists: PlaylistsModel { session.playlists }
    private var playback: Playback { session.playback }
    private var isPlaceholder: Bool { content.loadError == nil && !(content.isLoaded && home.isArranged) }

    var body: some View {
        Group {
            if content.isLoaded, home.isArranged, content.tracks.isEmpty {
                LibraryEmptyState(search: "", isFiltered: false)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                LibraryScrollView {
                    if layout.isMeasured { sections }
                }
                .scrollEdgeEffectStyle(.hard, for: .top)
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StatusBar(text: status)
        }
        .task(id: content.revision) {
            await home.update(from: content, playback: playback)
        }
        .task(id: playback.resumeAlbumID) {
            await home.updatePlayed(from: content, playback: playback)
        }
        .task(id: content.revision) {
            guard content.isLoaded else { return }
            session.artistSuggestions.arrange()
            await session.newReleases.arrange()
        }
        .overlay {
            if !content.isLoaded, let error = content.loadError {
                ContentUnavailableView("Library Unavailable", systemImage: "externaldrive.badge.exclamationmark", description: Text(error))
            }
        }
    }

    private var sections: some View {
        VStack(alignment: .leading, spacing: Self.sectionSpacing) {
            HStack(alignment: .firstTextBaseline, spacing: Spacing.m) {
                PageHeadline(title: String(localized: "Home"))
                    .fixedSize(horizontal: true, vertical: false)
                    .unredacted()
                Spacer(minLength: Spacing.m)
                summary
                Button("Edit Sections", systemImage: "slider.horizontal.3") { isEditingSections = true }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)
                    .pointerStyle(.link)
                    .help("Edit Sections")
                    .popover(isPresented: $isEditingSections, arrowEdge: .bottom) {
                        HomeSectionsEditor()
                    }
                    .unredacted()
            }
            .padding(.bottom, PageHeadline.contentGap - Self.sectionSpacing)
            ForEach(homeLayout.shown) { section in
                homeSection(section)
            }
        }
        .padding(PageHeadline.pageInset)
        .redacted(reason: isPlaceholder ? .placeholder : [])
        .disabled(isPlaceholder)
        .skeletonShimmer(isActive: isPlaceholder)
    }

    @ViewBuilder
    private func homeSection(_ section: HomeSection) -> some View {
        switch section {
        case .continueListening: continueListening
        case .recentlyPlayed: albumShelf("Recently Played", albums: Array(home.played.dropFirst()), rows: 1)
        case .favorites:
            FavoritesBand(session: session, favorites: home.favorites, isPlaceholder: isPlaceholder) {
                playlists.selection = .smart(.favorites)
            }
        case .recentlyAdded: albumShelf("Recently Added", albums: home.recent, rows: 2)
        case .newReleases: newReleases
        case .randomSongs: randomSongs
        case .featuredMix: featuredMix
        case .madeForYou:
            if playlists.showsMixShelf {
                MadeForYouShelf(session: session, isPlaceholder: isPlaceholder, columnCount: layout.homeColumns.decades)
            }
        case .playlists: playlistShelf
        case .smartPlaylists: smartShelf
        case .artists: artistSpotlight
        case .artistSuggestions: artistSuggestions
        case .decades: decadeShelf
        }
    }

    // MARK: - Random songs

    @ViewBuilder
    private var randomSongs: some View {
        let count = trackColumns.count * Self.randomRows
        let tracks = isPlaceholder ? Self.placeholderTracks(count) : Array(content.rows(for: home.randomTrackIDs).prefix(count))
        if !tracks.isEmpty {
            let ids = tracks.map(\.id)
            VStack(alignment: .leading, spacing: Spacing.m) {
                header("Random Songs") {
                    Group {
                        Button("Play", systemImage: "play.fill") { PagePlayback.play(ids, with: playback) }
                        Button("Shuffle", systemImage: "shuffle") { PagePlayback.shuffle(ids, with: playback) }
                    }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.borderless)
                    .pointerStyle(.link)
                }
                ArtistTrackGrid(title: nil, tracks: tracks, columns: trackColumns, session: session, pages: pages)
            }
        }
    }

    private var trackColumns: [GridItem] {
        Array(
            repeating: GridItem(.flexible(), spacing: Spacing.xl, alignment: .top),
            count: max(Self.minimumColumns, layout.homeColumns.library / 2)
        )
    }

    // MARK: - Continue listening

    @ViewBuilder
    private var continueListening: some View {
        if isPlaceholder {
            CoverHeroCard(
                eyebrow: String(localized: "Continue Listening"), title: Self.placeholderAlbum, subtitle: Self.placeholderArtist,
                coverID: nil, covers: session.covers, isGlass: true
            )
        } else if let album = home.played.first {
            CoverHeroCard(
                eyebrow: String(localized: "Continue Listening"),
                title: album.name.isEmpty ? String(localized: "Unknown Album") : album.name,
                subtitle: album.artist, coverID: album.coverArt, covers: session.covers,
                openTitle: { pages.open(.album(album.id)) },
                openSubtitle: { pages.open(.artist(album.artistKey)) },
                isGlass: true,
                isPlaying: playback.isPlaying(albumID: album.id),
                play: { playback.continueListening(to: album.id) }
            )
            .symbolContextMenu { albumMenu(album) }
        }
    }

    // MARK: - Artist spotlight

    @ViewBuilder
    private var artistSpotlight: some View {
        if isPlaceholder || home.spotlight.count >= Self.minimumSpotlight {
            ArtistSpotlightShelf(
                session: session, artists: home.spotlight, isPlaceholder: isPlaceholder, columns: spotlightColumns, pages: pages
            )
        }
    }

    private var spotlightColumns: Int {
        min(layout.homeColumns.spotlight, isPlaceholder ? SpotlightArtist.limit : max(home.spotlight.count, 1))
    }

    // MARK: - Featured mix

    private var featuredMix: some View {
        TimelineView(.everyMinute) { context in
            if let entry = MixShelf.featured(playlists.all, at: context.date), let mix = entry.playlist.mix {
                mixBand(entry, tint: mix.tint.vivid.color)
            } else if isPlaceholder, playlists.all.isEmpty {
                mixBand(nil, tint: Palette.neutralWash)
            }
        }
    }

    private func mixBand(_ entry: MixShelfEntry?, tint: Color) -> some View {
        let ids = entry.map { playlists.tracks(of: $0.id) } ?? []
        let title = entry?.title ?? Self.placeholderPlaylist
        let rows = content.rows(for: ids)
        let isCurrent = !isPlaceholder && playback.isPlaying(from: ids)
        let eyebrow = String(localized: "Made for You")
        let duration = Formats.totalDuration(seconds: rows.reduce(0) { $0 + $1.duration })
        return CascadeBand(
            eyebrow: eyebrow, title: title,
            summary: isPlaceholder ? Self.placeholderSongs : [songCount(ids.count), duration].joined(separator: " · "),
            covers: session.covers, coverIDs: PlaylistArtwork.coverIDs(of: rows, limit: Self.mixCovers), tint: tint,
            artwork: .wall, control: .play(isPlaying: isCurrent && playback.isPlaying),
            accessibilityLabel: Text(verbatim: "\(eyebrow), \(title)"),
            isPlaceholder: isPlaceholder,
            open: { if let entry { playlists.selection = .playlist(entry.id) } },
            play: { if isCurrent { playback.togglePlayPause() } else { PagePlayback.play(ids, with: playback) } },
            shuffle: { PagePlayback.shuffle(ids, with: playback) }
        )
        .symbolContextMenu { trackMenu(ids) }
    }

    // MARK: - Decades

    @ViewBuilder
    private var decadeShelf: some View {
        if isPlaceholder || home.decades.count >= Self.minimumDecades {
            VStack(alignment: .leading, spacing: Spacing.m) {
                header("Decades")
                LazyVGrid(columns: decadeColumns, alignment: .leading, spacing: Spacing.l) {
                    if isPlaceholder {
                        ForEach(Decade.startYears.prefix(decadeColumns.count), id: \.self) { year in
                            DecadeTile(
                                title: Self.placeholderDecade, detail: Self.placeholderSongs, startYear: year,
                                coverIDs: [], covers: session.covers
                            )
                        }
                    } else {
                        ForEach(home.decades) { decade in
                            decadeTile(decade)
                        }
                    }
                }
            }
        }
    }

    private func decadeTile(_ decade: Decade) -> some View {
        let songs = songCount(decade.trackIDs.count)
        return Button {
            PagePlayback.shuffle(decade.trackIDs, with: playback)
        } label: {
            DecadeTile(
                title: decade.title, detail: songs, startYear: decade.startYear,
                coverIDs: decade.coverIDs, covers: session.covers
            )
        }
        .buttonStyle(.plain)
        .pointerStyle(.link)
        .accessibilityLabel(Text(verbatim: decade.spokenTitle))
        .accessibilityValue(Text(verbatim: songs))
        .accessibilityHint(Text("Shuffle"))
        .help(Text(verbatim: decade.spokenTitle))
        .symbolContextMenu {
            Button("Shuffle", systemImage: "shuffle") { PagePlayback.shuffle(decade.trackIDs, with: playback) }
            Button("Play", systemImage: TrackMenuIcon.play) { PagePlayback.play(decade.trackIDs, with: playback) }
            Button("Play Next", systemImage: TrackMenuIcon.playNext) { playback.playNext(decade.trackIDs) }
            Button("Add to Up Next", systemImage: TrackMenuIcon.enqueue) { playback.enqueue(decade.trackIDs) }
        }
    }

    // MARK: - Shelves

    @ViewBuilder
    private func albumShelf(_ title: LocalizedStringKey, albums: [AlbumRow], rows: Int) -> some View {
        if isPlaceholder || !albums.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.m) {
                header(title)
                LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.xl) {
                    if isPlaceholder {
                        ForEach(0..<columns.count * rows, id: \.self) { index in
                            HomeTileSkeleton(index: index)
                        }
                    } else {
                        ForEach(albums.prefix(columns.count * rows)) { album in
                            AlbumTileButton(album: album, session: session, pages: pages)
                                .transition(.opacity)
                        }
                    }
                }
                .animation(reduceMotion || isPlaceholder ? nil : Motion.quick, value: layout.homeColumns.library)
            }
        }
    }

    @ViewBuilder
    private var artistSuggestions: some View {
        let artists = session.artistSuggestions.shelf
        if usesListenBrainz, showsArtistSuggestions, isPlaceholder || !artists.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.m) {
                header("Artists You Might Like")
                LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.xl) {
                    if isPlaceholder {
                        ForEach(0..<columns.count, id: \.self) { _ in
                            SuggestedArtistTile(name: Self.placeholderArtist, basis: Self.placeholderSongs, covers: session.covers)
                        }
                    }
                    ForEach(isPlaceholder ? [] : artists.prefix(columns.count)) { artist in
                        SuggestedArtistButton(artist: artist, session: session)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var newReleases: some View {
        let items = session.newReleases.items
        if showsNewReleases, usesMusicBrainz, isPlaceholder || !items.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.m) {
                header("New Releases")
                LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.xl) {
                    if isPlaceholder {
                        ForEach(0..<columns.count, id: \.self) { index in
                            HomeTileSkeleton(index: index)
                        }
                    }
                    ForEach(isPlaceholder ? [] : items.prefix(columns.count * 2)) { item in
                        Button {
                            if let albumID = item.albumID {
                                pages.open(.album(albumID))
                            } else if let url = item.release.url {
                                openURL(url)
                            }
                        } label: {
                            ReleaseTile(
                                title: item.release.title, artist: item.release.artist, detail: item.detail, badge: item.badge,
                                coverID: item.coverID, covers: session.covers
                            )
                        }
                        .buttonStyle(.plain)
                        .pointerStyle(.link)
                        .help(item.albumID == nil ? Text("Opens MusicBrainz") : Text(verbatim: item.release.title))
                    }
                }
            }
        }
    }

    @ViewBuilder
    private var playlistShelf: some View {
        if isPlaceholder || !playlists.regular.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.m) {
                header("Playlists") {
                    Button("Show All") { playlists.selection = .playlists }
                        .buttonStyle(.accentLink)
                }
                LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.xl) {
                    if isPlaceholder, playlists.regular.isEmpty {
                        ForEach(0..<columns.count, id: \.self) { index in
                            HomeTileSkeleton(index: index)
                        }
                    }
                    ForEach(playlists.regular.prefix(columns.count)) { playlist in
                        playlistCard(playlist)
                    }
                }
            }
        }
    }

    private func playlistCard(_ playlist: PlaylistsModel.Summary) -> some View {
        let ids = playlists.tracks(of: playlist.id)
        return PlaylistCard(
            name: playlist.name,
            detail: songCount(ids.count),
            coverIDs: PlaylistArtwork.coverIDs(of: content.rows(for: ids)),
            isReadOnly: playlist.isReadOnly,
            isKept: session.downloads.isKept(playlist: playlist.id),
            covers: session.covers,
            open: { playlists.selection = .playlist(playlist.id) },
            play: ids.isEmpty ? nil : { playback.play(trackIDs: ids, startAt: 0) }
        )
        .symbolContextMenu {
            Button("Play", systemImage: TrackMenuIcon.play) { playback.play(trackIDs: ids, startAt: 0) }
            Button("Shuffle", systemImage: "shuffle") { playback.playShuffled(ids) }
            Button("Play Next", systemImage: TrackMenuIcon.playNext) { playback.playNext(ids) }
            Button("Add to Up Next", systemImage: TrackMenuIcon.enqueue) { playback.enqueue(ids) }
        }
    }

    private var smartShelf: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            header("Smart Playlists")
            LazyVGrid(columns: Self.smartColumns, alignment: .leading, spacing: Spacing.m) {
                ForEach(SmartList.allCases) { list in
                    Button {
                        playlists.selection = .smart(list)
                    } label: {
                        SmartPlaylistCard(title: list.title, detail: songCount(smartLists.count(list)), systemImage: list.systemImage)
                    }
                    .buttonStyle(.plain)
                    .pointerStyle(.link)
                }
                ForEach(session.smartPlaylists.definitions) { playlist in
                    Button {
                        playlists.selection = .smartPlaylist(playlist.id)
                    } label: {
                        SmartPlaylistCard(
                            title: playlist.name, detail: songCount(session.smartPlaylists.count(playlist.id)),
                            systemImage: SmartPlaylists.systemImage
                        )
                    }
                    .buttonStyle(.plain)
                    .pointerStyle(.link)
                }
            }
        }
    }

    @ViewBuilder
    private var summary: some View {
        Text(verbatim: librarySentence.isEmpty ? Self.placeholderSentence : librarySentence)
            .font(CardFont.detail)
            .foregroundStyle(.secondary)
            .lineLimit(1, reservesSpace: true)
            .minimumScaleFactor(0.75)
            .opacity(librarySentence.isEmpty && !isPlaceholder ? 0 : 1)
    }

    // MARK: - Pieces

    private func header(_ title: LocalizedStringKey) -> some View {
        header(title) { EmptyView() }
    }

    private func header(_ title: LocalizedStringKey, @ViewBuilder trailing: () -> some View) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.title2.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: Spacing.m)
            trailing()
        }
    }

    @ViewBuilder
    private func trackMenu(_ ids: [String]) -> some View {
        Button("Play", systemImage: TrackMenuIcon.play) { PagePlayback.play(ids, with: playback) }
        Button("Shuffle", systemImage: "shuffle") { PagePlayback.shuffle(ids, with: playback) }
        Button("Play Next", systemImage: TrackMenuIcon.playNext) { playback.playNext(ids) }
        Button("Add to Up Next", systemImage: TrackMenuIcon.enqueue) { playback.enqueue(ids) }
    }

    @ViewBuilder
    private func albumMenu(_ album: AlbumRow) -> some View {
        let ids = playback.albumTrackIDs(album.id)
        Button("Play", systemImage: TrackMenuIcon.play) { PagePlayback.play(ids, with: playback) }
        Button("Shuffle", systemImage: "shuffle") { PagePlayback.shuffle(ids, with: playback) }
        Button("Play Next", systemImage: TrackMenuIcon.playNext) { playback.playNext(ids) }
        Button("Add to Up Next", systemImage: TrackMenuIcon.enqueue) { playback.enqueue(ids) }
        Divider()
        Button("Show Artist", systemImage: TrackMenuIcon.artist) { pages.open(.artist(album.artistKey)) }
    }

    struct Columns: Equatable {
        let spotlight: Int
        let library: Int
        let decades: Int

        init(width: CGFloat) {
            let available = width - Spacing.xl * 2
            spotlight = max(HomeView.minimumColumns, Int((available + Spacing.l) / (ArtistSpotlightShelf.cardMinimum + Spacing.l)))
            library = max(HomeView.minimumColumns, Int((available + Spacing.xl) / (CoverMetric.tileMinimum + Spacing.xl)))
            decades = max(HomeView.minimumColumns, Int((available + Spacing.l) / (HomeView.decadeMinimum + Spacing.l)))
        }
    }

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: Spacing.xl, alignment: .top), count: layout.homeColumns.library)
    }

    private var decadeColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: Spacing.l, alignment: .top), count: layout.homeColumns.decades)
    }

    private func songCount(_ count: Int) -> String {
        Formats.count(count, one: String(localized: "song"), many: String(localized: "songs"))
    }

    private var status: String {
        if let progress = app.syncProgress { return progress.label }
        guard content.isLoaded else { return String(localized: "Loading Library…") }
        guard !content.tracks.isEmpty else { return "" }
        return Formats.summary(tracks: content.tracks.count, seconds: content.totalDuration, bytes: content.totalSize)
    }

    private var librarySentence: String {
        guard home.artistCount > 0 else { return "" }
        let artists = home.artistCount == 1 ? String(localized: "1 artist") : String(localized: "\(home.artistCount.formatted()) artists")
        let albums = content.albums.count == 1 ? String(localized: "1 album") : String(localized: "\(content.albums.count.formatted()) albums")
        let songs = content.tracks.count == 1 ? String(localized: "1 song") : String(localized: "\(content.tracks.count.formatted()) songs")
        let server = app.accountList.title(for: session.account)
        return String(localized: "\(artists), \(albums) and \(songs) on \(server)")
    }

    private static let sectionSpacing: CGFloat = Spacing.xxl + Spacing.s
    private static let placeholderSentence = "000 artists, 000 albums and 000 songs on server"
    private static let minimumColumns = 2
    private static let minimumDecades = 2
    private static let randomRows = 3
    private static let decadeMinimum: CGFloat = 240
    private static let minimumSpotlight = 3
    private static let placeholderDecade = "’80s"
    private static let placeholderSongs = "240 songs"
    private static let smartColumns = [
        GridItem(.adaptive(minimum: 220, maximum: 320), spacing: Spacing.m, alignment: .top)
    ]
    private static let placeholderArtist = "Artist Name"
    private static let mixCovers = 12
    private static let placeholderAlbum = "Album Title"
    private static let placeholderPlaylist = "Playlist"

    private static func placeholderTracks(_ count: Int) -> [TrackRow] {
        (0..<count).map { index in
            TrackRow(
                id: "placeholder-\(index)", title: "Song Title", artist: placeholderArtist, album: placeholderAlbum, albumID: nil,
                albumArtist: placeholderArtist, albumArtistID: nil, duration: 200
            )
        }
    }
}

private struct HomeTileSkeleton: View {
    let index: Int

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.s - Spacing.xxs) {
            RoundedRectangle(cornerRadius: Radius.tile, style: .continuous)
                .fill(.quaternary)
                .aspectRatio(1, contentMode: .fit)
            VStack(alignment: .leading, spacing: Spacing.xxs) {
                Text(verbatim: Self.titles[index % Self.titles.count])
                    .font(AlbumNameLinks.titleFont)
                Text(verbatim: Self.artists[index % Self.artists.count])
                    .font(AlbumNameLinks.artistFont)
            }
            .lineLimit(1)
        }
        .accessibilityHidden(true)
    }

    private static let titles = ["Album Title", "A Longer Album Title", "Record", "Another Album", "EP", "Title Here"]
    private static let artists = ["Artist Name", "Artist", "Another Artist", "Band Name"]
}
#endif
