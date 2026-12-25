#if os(macOS)
import DesignSystem
import LibraryStore
import NavidromeKit
import yl33lyMusicCore
import SwiftUI
import Tokens

struct AlbumPageView: View {
    let albumID: String
    let session: AppModel.Session
    let pages: LibraryPageStack

    @Environment(\.undoManager) private var undoManager
    @Environment(\.openURL) private var openURL
    @State private var page = Page()
    @State private var showsTrackProgress = false
    @State private var selection = Set<TrackRow.ID>()
    @State private var artworkAccent = HeaderAccentState()
    @AppStorage(SettingsKey.headerCoverColors, store: AppProfile.defaults) private var usesCoverColors = true
    @State private var missingTracks = MissingTracksLookup()
    @AppStorage(SettingsKey.usesMusicBrainz, store: AppProfile.defaults) private var usesMusicBrainz = true
    @AppStorage(SettingsKey.showMissingAlbumTracks, store: AppProfile.defaults) private var showMissingAlbumTracks = false

    nonisolated struct Page: Sendable {
        var id: String?
        var album: AlbumRow?
        var tracks: [TrackRow] = []
        var more: [AlbumRow] = []
        var duration = 0
        var isReady = false
        var trackGeneration = 0
    }

    private struct Inputs: Hashable {
        var revision: Int
        var albumID: String
    }

    private static let buttonsWidth = PlaylistHeader.buttonsWidth
    private static let titleTracking: CGFloat = -0.4
    private static let avatarSide = DetailHeaderInsets.metadataHeight

    private static let summaryPlaceholder = "00 songs, 00 minutes"

    private var playback: Playback { session.playback }

    var body: some View {
        List {
            header
            if !page.tracks.isEmpty || !page.isReady {
                Group {
                    if page.isReady {
                        trackTable
                    } else if showsTrackProgress {
                        ProgressView("Loading Library…")
                            .controlSize(.small)
                    } else {
                        Color.clear.frame(height: 1)
                            .accessibilityHidden(true)
                    }
                }
                .listRowInsets(EdgeInsets())
                .listRowSeparator(.hidden)
                .transaction { $0.animation = nil }
            }
            if page.isReady, info.date != nil || info.copyright != nil {
                releaseFooter
            }
            if !page.more.isEmpty {
                moreSection
            }
        }
        .listStyle(.plain)
        .contentMargins(.top, 0, for: .scrollContent)
        .tint(accentColor)
        .onChange(of: usesMusicBrainz, initial: true) { _, isOn in missingTracks.isAllowed = isOn }
        .task(id: missingTracks.albumRetry) {
            await missingTracks.loadAlbum { try await session.client.album(id: albumID).album }
        }
        .task(id: missingTracks.request(byDefault: showMissingAlbumTracks)) {
            await missingTracks.loadTracks(for: missingTracks.request(byDefault: showMissingAlbumTracks))
        }
        .overlay {
            if page.isReady, page.album == nil, page.tracks.isEmpty {
                ContentUnavailableView("Album Not Found", systemImage: "square.stack")
            }
        }
        .task(id: page.isReady) {
            showsTrackProgress = false
            guard !page.isReady else { return }
            try? await Task.sleep(for: .milliseconds(200))
            guard !Task.isCancelled else { return }
            showsTrackProgress = true
        }
        .task(id: Inputs(revision: session.content.revision, albumID: albumID)) {
            if page.id != albumID {
                page = Page(id: albumID, album: session.content.albums.first { $0.id == albumID })
            }
            guard session.content.isLoaded else { return }
            var loaded = await Self.load(albumID: albumID, albums: session.content.albums, tracks: session.content.tracks)
            guard !Task.isCancelled else { return }
            loaded.trackGeneration = page.trackGeneration + (page.tracks == loaded.tracks ? 0 : 1)
            page = loaded
        }
        .safeAreaInset(edge: .bottom, spacing: 0) {
            StatusBar(text: page.isReady ? summary : String(localized: "Loading Library…"))
        }
        .trackMenuContext(menuContext)
    }

    // MARK: - Header

    private var title: String {
        let name = page.album?.name ?? page.tracks.first?.album ?? ""
        return name.isEmpty ? String(localized: "Unknown Album") : name
    }

    private var artistName: String {
        let name = page.album?.artist ?? page.tracks.first?.albumArtist ?? ""
        return name.isEmpty ? String(localized: "Unknown Artist") : name
    }

    private var artistKey: String? {
        page.album?.artistKey ?? page.tracks.first?.albumArtistKey
    }

    private var info: ReleaseInfo {
        ReleaseInfo(release: missingTracks.release, album: page.album)
    }

    private var kicker: String {
        var parts = [info.kind.title]
        if let genres = page.album?.genres, !genres.isEmpty { parts.append(genres.joined(separator: ", ")) }
        return parts.joined(separator: " · ")
    }

    private var details: String {
        var parts: [String] = []
        if let year = info.year { parts.append(String(year)) }
        if page.isReady, !page.tracks.isEmpty { parts.append(summary) }
        return parts.joined(separator: " · ")
    }

    private var artistCoverID: String? {
        artistKey.flatMap { session.content.artistCovers.coverArt(artistKey: $0) }
    }

    private var coverID: String? {
        page.album?.coverArt ?? page.tracks.first?.coverArt
    }

    private var coverAccent: CoverAccent? {
        usesCoverColors ? artworkAccent.value(for: coverID, covers: session.covers) : nil
    }

    private var accentColor: Color { HeaderAccents.color(coverAccent) }

    private var summary: String {
        let count = page.tracks.count
        let songs = count == 1 ? String(localized: "1 song") : String(localized: "\(count.formatted()) songs")
        return songs + ", " + Formats.totalDuration(seconds: page.duration)
    }

    private var isPlaceholder: Bool {
        !page.isReady && page.album == nil
    }

    private var header: some View {
        HStack(alignment: .bottom, spacing: Spacing.xxl) {
            Group {
                if isPlaceholder {
                    RoundedRectangle(cornerRadius: Radius.artwork).fill(.quaternary)
                } else {
                    CoverView(id: coverID, size: .large, covers: session.covers)
                        .clipShape(.rect(cornerRadius: Radius.artwork))
                        .elevation(.artwork)
                }
            }
            .frame(width: PlaylistHeader.artworkSide, height: PlaylistHeader.artworkSide)
            headerText
                .redacted(reason: isPlaceholder ? .placeholder : [])
            Spacer(minLength: 0)
        }
        .skeletonShimmer(isActive: isPlaceholder)
        .modifier(DetailHeaderInsets(horizontal: Spacing.l))
        .listRowInsets(EdgeInsets())
        .tint(accentColor)
        .background(OverlayScroller())
        .task(id: coverID) {
            let id = coverID
            let accent = await HeaderAccents.accent(of: id, covers: session.covers)
            guard !Task.isCancelled else { return }
            artworkAccent.update(accent, for: id)
        }
        .listRowSeparator(.hidden)
    }

    private var releaseFooter: some View {
        VStack(alignment: .leading, spacing: Spacing.xxs) {
            if let date = info.date {
                Text(date)
            }
            if let copyright = info.copyright {
                Text(verbatim: copyright)
            }
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .textSelection(.enabled)
        .padding(.horizontal, Spacing.s)
        .padding(.top, Spacing.m)
        .listRowSeparator(.hidden)
        .selectionDisabled()
    }

    private var headerText: some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            Text(kicker)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
            Text(title)
                .font(.largeTitle.weight(.bold))
                .tracking(Self.titleTracking)
                .lineLimit(2)
                .textSelection(.enabled)
            HStack(spacing: Spacing.s) {
                if artistCoverID != nil {
                    ArtistImage(id: artistCoverID, size: .thumbnail, covers: session.covers)
                        .frame(width: Self.avatarSide, height: Self.avatarSide)
                }
                artistLink
                if !details.isEmpty || !page.isReady {
                    Text(verbatim: "·")
                        .foregroundStyle(.tertiary)
                    Text(page.isReady ? details : Self.summaryPlaceholder)
                        .foregroundStyle(.secondary)
                        .redacted(reason: page.isReady ? [] : .placeholder)
                }
            }
            .font(.title3)
            .lineLimit(1)
            .frame(minHeight: DetailHeaderInsets.metadataHeight)
            .padding(.top, Spacing.xxs)
            HStack(spacing: Spacing.m) {
                PlayShuffleButtons(
                    emphasis: .tinted(accentColor),
                    play: { PagePlayback.play(page.tracks.map(\.id), with: playback) },
                    shuffle: { PagePlayback.shuffle(page.tracks.map(\.id), with: playback) }
                )
                .animation(Motion.quick, value: coverAccent)
                .frame(width: Self.buttonsWidth)
                .disabled(page.tracks.isEmpty)

                missingTracksMenu
            }
            .padding(.top, Spacing.m)
        }
    }

    @ViewBuilder
    private var artistLink: some View {
        let artists = page.album?.linkedArtists(in: page.tracks) ?? []
        if artists.count > 1 {
            HStack(spacing: 0) {
                ForEach(Array(artists.enumerated()), id: \.element.key) { index, artist in
                    if index > 0 {
                        Text(verbatim: artists.nameSeparator)
                            .foregroundStyle(.secondary)
                    }
                    Button(artist.name) { pages.open(.artist(artist.key)) }
                        .buttonStyle(.link(accentColor))
                        .help("Show Artist")
                }
            }
            .fontWeight(.semibold)
        } else if let artistKey {
            Button {
                pages.open(.artist(artistKey))
            } label: {
                Text(artistName)
                    .fontWeight(.semibold)
            }
            .buttonStyle(.link(accentColor))
            .help("Show Artist")
        } else {
            Text(artistName)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
        }
    }

    // MARK: - Songs

    private var trackMatch: ReleaseTrackMatch? {
        missingTracks.match(page.tracks, byDefault: showMissingAlbumTracks)
    }

    private var missingTracksMenu: some View {
        Menu {
            Toggle("Show Missing Album Tracks", isOn: Binding(
                get: { missingTracks.isAvailable && missingTracks.isShown(byDefault: showMissingAlbumTracks) },
                set: { missingTracks.choice = $0 }
            ))
            .disabled(!missingTracks.isAvailable)

            if let status = missingTracks.status(of: page.tracks, byDefault: showMissingAlbumTracks) {
                Text(status)
            }

            if missingTracks.canRetry(byDefault: showMissingAlbumTracks) {
                Button("Try Again", systemImage: "arrow.clockwise") { missingTracks.retry() }
            }

            if let url = missingTracks.releaseURL {
                Divider()
                Button("MusicBrainz", systemImage: "arrow.up.right") { openURL(url) }
            }
        } label: {
            Image(systemName: "music.note.list")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(width: 28, height: 28)
                .contentShape(.circle)
                .glassEffect(.regular.interactive(), in: .circle)
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .pointerStyle(page.tracks.isEmpty ? .default : .link)
        .disabled(page.tracks.isEmpty)
        .help("Missing Tracks")
        .accessibilityLabel("Missing Tracks")
    }

    private var trackTable: some View {
        let missing: [ReleaseTrack]
        let placements: [TrackRow.ID: ReleaseTrack]
        if case .matched(let tracks, let matchedPositions) = trackMatch {
            missing = tracks
            placements = matchedPositions
        } else {
            missing = []
            placements = [:]
        }
        return TrackTable(
            rows: page.tracks, generation: page.trackGeneration, layout: 0,
            selection: $selection, sort: .constant(nil), content: session.content,
            playlists: session.playlists, onReveal: reveal,
            onRate: { value, id in session.content.setRating(value, for: [id], undoManager: undoManager) },
            onStar: { starred, id in session.content.setStarred(starred, for: [id], undoManager: undoManager) },
            nowPlaying: playback.track.map { NowPlayingMark(id: $0.id, isPlaying: playback.isPlaying) },
            actions: TrackTable.Actions(
                play: { playback.play(trackIDs: page.tracks.map(\.id), startAt: $0) },
                playOnly: { playback.play(trackIDs: $0, startAt: 0) },
                playNext: { playback.playNext($0) },
                enqueue: { playback.enqueue($0) },
                togglePlayPause: { playback.togglePlayPause() }
            ),
            downloads: session.downloads,
            albumDetail: .init(missing: missing, placements: placements, showsArtist: page.tracks.contains(where: \.hasGuestArtists))
        )
        .id(albumID)
    }

    private var moreSection: some View {
        Section {
            ScrollView(.horizontal) {
                LazyHStack(alignment: .top, spacing: Spacing.l) {
                    ForEach(page.more) { album in
                        AlbumTileButton(album: album, session: session, pages: pages)
                            .frame(width: CoverMetric.shelf)
                    }
                }
                .padding(.vertical, Spacing.s)
                .padding(.horizontal, Spacing.xs)
            }
            .listRowSeparator(.hidden)
        } header: {
            Text("More by \(artistName)")
                .font(.title3.weight(.semibold))
                .foregroundStyle(.primary)
                .padding(.top, Spacing.l)
        }
    }

    // MARK: - Playback and menus

    private func play(_ ids: Set<TrackRow.ID>) {
        let all = page.tracks.map { $0.id }
        let chosen = all.filter { ids.contains($0) }
        if chosen.count == 1, let index = all.firstIndex(of: chosen[0]) {
            playback.play(trackIDs: all, startAt: index)
        } else if !chosen.isEmpty {
            playback.play(trackIDs: chosen, startAt: 0)
        }
    }

    private var menuContext: TrackMenuContext {
        TrackMenuContext(
            ids: selection, ordered: { page.tracks.map { $0.id }.filter { selection.contains($0) } },
            content: session.content, playlists: session.playlists, reveal: { reveal($0) },
            playback: playback, play: { play(selection) }
        )
    }

    private func reveal(_ wanted: BrowserSelection) {
        session.playlists.reveal = wanted
        session.playlists.selection = .music
    }

    @concurrent
    private nonisolated static func load(albumID: String, albums: [AlbumRow], tracks: [TrackRow]) async -> Page {
        let album = albums.first { $0.id == albumID }
        let discs = Discography.discs(albumID: albumID, in: tracks)
        let ordered = discs.flatMap { $0.tracks }
        let more = album.map { Discography.moreAlbums(like: $0, in: albums) } ?? []
        let duration = ordered.reduce(0) { $0 + $1.duration }
        return Page(
            id: albumID, album: album, tracks: ordered, more: more, duration: duration,
            isReady: true
        )
    }
}

#endif
