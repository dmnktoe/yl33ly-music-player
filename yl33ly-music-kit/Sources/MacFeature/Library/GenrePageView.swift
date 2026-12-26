#if os(macOS)
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct GenrePageView: View {
    let genre: String
    let session: AppModel.Session

    @State private var summary = Summary()
    @AppStorage(SettingsKey.showPlaylistHeader, store: AppProfile.defaults) private var showsHeader = true

    nonisolated struct Summary: Sendable {
        var albumCount = 0
        var trackIDs: [String] = []
        var duration = 0
        var isReady = false
    }

    private struct Inputs: Hashable {
        var revision: Int
        var genre: String
    }

    private var playback: Playback { session.playback }

    var body: some View {
        VStack(spacing: 0) {
            header
                .collapsible(isShown: showsHeader, height: HeaderMetrics.height)
            TrackListView(
                content: session.content, playback: playback, playlists: session.playlists,
                filter: TrackFilter(genre: genre), section: .genres, onReveal: reveal
            )
        }
        .environment(\.offersPlaylistHeader, true)
        .animation(CollapsibleHeader.motion, value: showsHeader)
        .task(id: Inputs(revision: session.content.revision, genre: genre)) {
            guard session.content.isLoaded else { return }
            let loaded = await Self.load(genre: genre, albums: session.content.albums, tracks: session.content.tracks)
            guard !Task.isCancelled else { return }
            summary = loaded
        }
    }

    private var header: some View {
        HStack(spacing: Spacing.xxl) {
            GenreArtworkView(genre: genre)
                .frame(width: HeaderMetrics.artworkSide)
                .clipShape(.rect(cornerRadius: Radius.artwork, style: .continuous))
                .elevation(.tile)
                .frame(height: HeaderMetrics.artworkSide)
            PlaylistHeaderText(
                title: genre, details: summary.isReady ? counts : " ",
                accent: .primary, trackIDs: summary.trackIDs, playback: playback
            )
            Spacer(minLength: 0)
        }
        .modifier(DetailHeaderInsets())
        .coverHeader(coverIDs, covers: session.covers)
    }

    private var coverIDs: [String] {
        PlaylistArtwork.coverIDs(of: session.content.rows(for: Array(summary.trackIDs.prefix(HeaderMetrics.sampledRows))))
    }

    private var counts: String {
        let count = summary.albumCount
        let albums = count == 1 ? String(localized: "1 album") : String(localized: "\(count.formatted()) albums")
        return [albums, Formats.songCount(summary.trackIDs.count), Formats.totalDuration(seconds: summary.duration)]
            .joined(separator: " · ")
    }

    private func reveal(_ selection: BrowserSelection) {
        session.playlists.reveal = selection
        session.playlists.selection = .music
    }

    nonisolated static func trackIDs(of genre: String, in tracks: [TrackRow]) -> [String] {
        TrackFilter(genre: genre).apply(to: tracks).sorted(using: TrackSort(.albumArtist)).map(\.id)
    }

    @concurrent
    private nonisolated static func load(genre: String, albums: [AlbumRow], tracks: [TrackRow]) async -> Summary {
        let albums = TrackFilter(genre: genre).apply(to: albums)
        let rows = TrackFilter(genre: genre).apply(to: tracks).sorted(using: TrackSort(.albumArtist))
        return Summary(
            albumCount: albums.count, trackIDs: rows.map(\.id),
            duration: rows.reduce(0) { $0 + $1.duration }, isReady: true
        )
    }
}
#endif
