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
                TopSongsHeader(rows: rows, session: session) { pages.open(.artist($0)) }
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
        List(selection: $selection) {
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
    let openArtist: (String) -> Void

    @State private var artworkAccent = HeaderAccentState()

    private var playback: Playback { session.playback }
    private var leader: TrackRow { rows[0] }
    private var ids: [String] { rows.map(\.id) }

    private var coverAccent: CoverAccent? { artworkAccent.value(for: leader.coverArt, covers: session.covers) }

    private var accentColor: Color { HeaderAccents.color(coverAccent) }

    private var details: String {
        [
            Formats.count(rows.count, one: String(localized: "song"), many: String(localized: "songs")),
            playCount(rows.reduce(0) { $0 + $1.playCount }),
        ].joined(separator: " · ")
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: Spacing.xxl) {
            podium
            VStack(alignment: .leading, spacing: Spacing.xs) {
                Text("Smart Playlist")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                Text(SmartList.mostPlayed.title)
                    .font(.largeTitle.weight(.bold))
                    .tracking(PlaylistHeader.titleTracking)
                    .lineLimit(2)
                    .textSelection(.enabled)
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: details)
                    .font(.title3)
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
                    .lineLimit(1)
                    .frame(minHeight: DetailHeaderInsets.metadataHeight)
                    .padding(.top, Spacing.xxs)
                let isSource = playback.isPlaying(fromAnyOrderOf: ids)
                PlayShuffleButtons(
                    emphasis: .tinted(accentColor),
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
                entries: PlayLeader.artists(of: rows).map { artist in
                    TopArtistsPanel.Entry(id: artist.id, name: artist.name, detail: playCount(artist.plays))
                },
                session: session, open: openArtist
            )
            .frame(maxHeight: .infinity, alignment: .center)
        }
        .modifier(DetailHeaderInsets())
        .frame(height: PlaylistHeader.height)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            LinearGradient(
                colors: [accentColor.opacity(coverAccent == nil ? 0 : PlaylistHeader.washOpacity), .clear],
                startPoint: .top, endPoint: .bottom
            )
        }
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
        .background(alignment: .top) {
            CoverGlow(coverIDs: rows.prefix(Self.places).map(\.coverArt), covers: session.covers, side: Self.glowSide)
        }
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
    private static let firstSide: CGFloat = 120
    private static let otherSide: CGFloat = 84
    private static let firstMedal: CGFloat = 38
    private static let otherMedal: CGFloat = 30
    private static let glowSide: CGFloat = 220
}
#endif
