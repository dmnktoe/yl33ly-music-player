#if os(macOS)
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct TopSongsView: View {
    let session: AppModel.Session
    let smartLists: SmartLists
    let pages: LibraryPageStack

    @State private var visibleOrder: [String]?
    @State private var selection = Set<TrackRow.ID>()
    @AppStorage(SettingsKey.showPlaylistHeader, store: AppProfile.defaults) private var showsHeader = true

    private var playback: Playback { session.playback }

    var body: some View {
        let ranked = smartLists.trackIDs[.mostPlayed] ?? []
        // Detail pages cover the chart without removing it from the view hierarchy.
        let keepOrder = pages.currentEntry == nil && !playback.isShuffled
            && playback.isPlaying(fromAnyOrderOf: ranked)
        let rows = session.content.rows(for: keepOrder ? (visibleOrder ?? ranked) : ranked)
        VStack(spacing: 0) {
            if !rows.isEmpty {
                TopSongsHeader(rows: rows, session: session)
                    .collapsible(isShown: showsHeader, height: PlaylistHeader.height)
            }
            list(rows)
        }
        .environment(\.offersPlaylistHeader, true)
        .animation(CollapsibleHeader.motion, value: showsHeader)
        .onChange(of: keepOrder, initial: true) { _, active in
            visibleOrder = active ? ranked : nil
        }
        .onDisappear { visibleOrder = nil }
    }

    private func list(_ rows: [TrackRow]) -> some View {
        let artists = PlayLeader.artists(of: rows)
        return List(selection: $selection) {
            if artists.count >= TopArtistsPanel.minimum {
                TopArtistsShelf(
                    entries: artists.map { artist in
                        TopArtistsPanel.Entry(
                            id: artist.id, name: artist.name,
                            detail: Formats.count(artist.plays, one: String(localized: "play"), many: String(localized: "plays"))
                        )
                    },
                    session: session
                ) { pages.open(.artist($0)) }
                .listRowInsets(EdgeInsets())
                .listRowSeparator(.hidden)
            }
            ForEach(rows.indices, id: \.self) { index in
                CompactTrackRow(
                    track: rows[index], covers: session.covers, layout: .ranking(index + 1),
                    isCurrent: playback.track?.id == rows[index].id, isPlaying: playback.isPlaying,
                    isSelected: selection.contains(rows[index].id), openArtist: { pages.open(.artist($0)) },
                    openAlbum: { pages.open(.album($0)) }
                )
                .tag(rows[index].id)
            }
        }
        .listStyle(.inset)
        .symbolContextMenu(forSelectionType: TrackRow.ID.self) { ids in
            PageTrackMenu(rows: rows.filter { ids.contains($0.id) }, session: session, pages: pages) { play(ids, in: rows) }
        } primaryAction: { ids in
            play(ids, in: rows)
        }
        .overlay {
            if session.content.isLoaded, rows.isEmpty {
                ContentUnavailableView(
                    SmartList.mostPlayed.title, systemImage: SmartList.mostPlayed.systemImage,
                    description: Text(SmartList.mostPlayed.emptyDescription)
                )
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StatusBar(text: rows.isEmpty ? "" : Formats.summary(
                tracks: rows.count, seconds: rows.reduce(0) { $0 + $1.duration }, bytes: rows.reduce(0) { $0 + $1.size }
            ))
        }
        .trackMenuContext(TrackMenuContext(
            ids: selection, ordered: { rows.map(\.id).filter { selection.contains($0) } },
            content: session.content, playlists: session.playlists, reveal: { reveal($0) },
            playback: playback, play: { play(selection, in: rows) }
        ))
    }

    // MARK: - Playback

    private func play(_ ids: Set<TrackRow.ID>, in rows: [TrackRow]) {
        let all = rows.map(\.id)
        let chosen = all.filter { ids.contains($0) }
        if chosen.count == 1, let index = all.firstIndex(of: chosen[0]) {
            playback.play(trackIDs: all, startAt: index)
        } else if !chosen.isEmpty {
            playback.play(trackIDs: chosen, startAt: 0)
        }
    }

    private func reveal(_ wanted: BrowserSelection) {
        session.playlists.reveal = wanted
        session.playlists.selection = .music
    }

}

private struct TopSongsHeader: View {
    let rows: [TrackRow]
    let session: AppModel.Session

    @State private var artworkAccent = HeaderAccentState()
    @AppStorage(SettingsKey.headerCoverColors, store: AppProfile.defaults) private var usesCoverColors = true

    private var playback: Playback { session.playback }
    private var leader: TrackRow { rows[0] }
    private var ids: [String] { rows.map(\.id) }

    private var mosaic: [String] {
        CompilationMosaic.tiles(PlaylistArtwork.coverIDs(of: rows.prefix(Self.sampledRows)))
    }

    private var coverAccent: CoverAccent? {
        usesCoverColors ? artworkAccent.value(for: leader.coverArt, covers: session.covers) : nil
    }

    private var accentColor: Color { HeaderAccents.color(coverAccent) }

    private var details: String {
        [
            Formats.count(rows.count, one: String(localized: "song"), many: String(localized: "songs")),
            playCount(rows.reduce(0) { $0 + $1.playCount }),
        ].joined(separator: " · ")
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: Spacing.xxl) {
            PlaylistArtwork(coverIDs: mosaic, covers: session.covers)
                .frame(width: PlaylistHeader.artworkSide, height: PlaylistHeader.artworkSide)
                .clipShape(.rect(cornerRadius: Radius.artwork))
                .elevation(.artwork)
            PlaylistHeaderText(
                kicker: String(localized: "Smart Playlist"), title: SmartList.mostPlayed.title, details: details,
                accent: accentColor, trackIDs: ids, playback: playback
            )
            .layoutPriority(1)
            Spacer(minLength: Spacing.l)
            ViewThatFits(in: .horizontal) {
                podium
                Color.clear.frame(width: 0, height: 0)
            }
            .frame(maxHeight: .infinity, alignment: .center)
        }
        .modifier(DetailHeaderInsets())
        .frame(height: PlaylistHeader.height)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            TopSongsBackdrop(coverIDs: rows.prefix(Self.places).map(\.coverArt), covers: session.covers)
        }
        .environment(\.colorScheme, .dark)
        .tint(accentColor)
        .animation(Motion.standard, value: coverAccent)
        .task(id: leader.coverArt) {
            let id = leader.coverArt
            let accent = await HeaderAccents.accent(of: id, covers: session.covers)
            guard !Task.isCancelled else { return }
            artworkAccent.update(accent, for: id)
        }
    }

    private var podium: some View {
        HStack(alignment: .bottom, spacing: Spacing.m) {
            if rows.count > 1 { place(2) }
            place(1)
            if rows.count > 2 { place(3) }
        }
        .fixedSize()
    }

    private func place(_ rank: Int) -> some View {
        let track = rows[rank - 1]
        let side = rank == 1 ? Self.firstSide : Self.otherSide
        let medal = rank == 1 ? Self.firstMedal : Self.otherMedal
        return Button {
            playback.play(trackIDs: ids, startAt: rank - 1)
        } label: {
            PodiumTile(
                rank: rank, title: track.title, detail: playCount(track.playCount), coverID: track.coverArt,
                covers: session.covers, side: side, medal: medal
            )
        }
        .buttonStyle(.plain)
        .podiumMedal(rank: rank, tile: side, medal: medal)
        .help(Text(verbatim: "\(track.title) – \(track.artist)"))
    }

    private func playCount(_ count: Int) -> String {
        Formats.count(count, one: String(localized: "play"), many: String(localized: "plays"))
    }

    private static let places = 3
    private static let sampledRows = 60
    private static let firstSide: CGFloat = 112
    private static let otherSide: CGFloat = 80
    private static let firstMedal: CGFloat = 36
    private static let otherMedal: CGFloat = 28
}
private struct TopSongsBackdrop: View {
    let coverIDs: [String?]
    let covers: CoverArtCache

    var body: some View {
        GeometryReader { proxy in
            let count = CGFloat(max(coverIDs.count, 1))
            let side = max(proxy.size.width / count, proxy.size.height) * Self.reach
            ZStack {
                Self.night
                ForEach(Array(coverIDs.enumerated()), id: \.offset) { index, id in
                    CoverView(id: id, size: .thumbnail, covers: covers)
                        .frame(width: side, height: side)
                        .clipShape(.circle)
                        .blur(radius: side * Self.blurShare)
                        .position(
                            x: proxy.size.width * (CGFloat(index) + 0.5) / count,
                            y: proxy.size.height * Self.rise
                        )
                }
                .saturation(Self.saturation)
                .opacity(Self.glow)
                LinearGradient(
                    colors: [.clear, Self.night.opacity(Self.veil)], startPoint: .top, endPoint: .bottom
                )
            }
        }
        .clipped()
        .accessibilityHidden(true)
    }

    private static let night = Color(red: 0.05, green: 0.05, blue: 0.07)
    private static let reach: CGFloat = 1.5
    private static let blurShare: CGFloat = 0.28
    private static let rise: CGFloat = 0.3
    private static let saturation = 1.5
    private static let glow = 0.6
    private static let veil = 0.7
}
#endif
