#if os(macOS)
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct MadeForYouShelf: View {
    let session: AppModel.Session
    var isPlaceholder = false
    let columnCount: Int
    var titleFont = Font.title2.weight(.semibold)
    var includesChosen = true

    @State private var showsAll = false

    private var playlists: PlaylistsModel { session.playlists }

    var body: some View {
        if hasEntries {
            TimelineView(.everyMinute) { context in
                let entries = MixShelf.arrange(playlists.all, chosen: includesChosen ? playlists.shelfChoices : [], at: context.date)
                VStack(alignment: .leading, spacing: Spacing.m) {
                    header(offersMore: entries.count > limit)
                    LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.l) {
                        ForEach(showsAll ? entries : Array(entries.prefix(limit))) { entry in
                            MadeForYouCard(entry: entry, session: session, now: context.date)
                        }
                    }
                }
            }
        } else if isPlaceholder, playlists.all.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.m) {
                header(offersMore: false)
                LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.l) {
                    ForEach(0..<limit, id: \.self) { _ in
                        MixTile(title: Self.placeholderTitle, detail: Self.placeholderDetail, look: .artwork([]), covers: session.covers)
                    }
                }
            }
        }
    }

    private func header(offersMore: Bool) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text("Made for You")
                .font(titleFont)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: Spacing.m)
            if offersMore {
                Button(showsAll ? "Show Less" : "Show All") {
                    withAnimation(Motion.standard) { showsAll.toggle() }
                }
                .buttonStyle(.accentLink)
            }
        }
    }

    private var hasEntries: Bool {
        includesChosen ? playlists.hasShelfEntries : !playlists.ownSectionMixes.isEmpty
    }

    private var limit: Int { columnCount * Self.rows }

    private var columns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: Spacing.l, alignment: .top), count: columnCount)
    }

    private static let rows = 2
    private static let placeholderTitle = "Playlist"
    private static let placeholderDetail = "Updated today"
}

private struct MadeForYouCard: View {
    let entry: MixShelfEntry
    let session: AppModel.Session
    let now: Date

    @State private var isHovering = false

    private var playlists: PlaylistsModel { session.playlists }
    private var playback: Playback { session.playback }

    var body: some View {
        let ids = playlists.tracks(of: entry.id)
        let isCurrent = playback.isPlaying(from: ids)
        Button { playlists.selection = .playlist(entry.id) } label: {
            MixTile(title: entry.title, detail: detail(ids), look: look(ids), covers: session.covers)
        }
        .buttonStyle(.plain)
        .pointerStyle(.link)
        .overlay(alignment: .topTrailing) {
            if !ids.isEmpty, isHovering || isCurrent {
                CoverPlayButton(
                    isCurrent && playback.isPlaying ? String(localized: "Pause") : String(localized: "Play \(entry.title)"),
                    isPlaying: isCurrent && playback.isPlaying
                ) {
                    if isCurrent { playback.togglePlayPause() } else { PagePlayback.play(ids, with: playback) }
                }
                .padding(Spacing.m)
                .transition(.opacity)
            }
        }
        .onHover { hovering in
            withAnimation(Motion.quick) { isHovering = hovering }
        }
        .symbolContextMenu {
            Button("Play", systemImage: TrackMenuIcon.play) { PagePlayback.play(ids, with: playback) }
            Button("Shuffle", systemImage: "shuffle") { PagePlayback.shuffle(ids, with: playback) }
            Button("Play Next", systemImage: TrackMenuIcon.playNext) { playback.playNext(ids) }
            Button("Add to Up Next", systemImage: TrackMenuIcon.enqueue) { playback.enqueue(ids) }
            if entry.playlist.mix == nil {
                Divider()
                ShelfChoiceButton(playlistID: entry.id, playlists: playlists)
            }
        }
    }

    private func detail(_ ids: [String]) -> String {
        entry.playlist.mix?.freshness(on: now)
            ?? Formats.count(ids.count, one: String(localized: "song"), many: String(localized: "songs"))
    }

    private func look(_ ids: [String]) -> MixTile.Look {
        if let mix = entry.playlist.mix { return .symbol(mix.systemImage, tint: mix.tint.color) }
        return .artwork(PlaylistArtwork.coverIDs(of: session.content.rows(for: ids)))
    }
}

struct ShelfChoiceButton: View {
    let playlistID: String
    let playlists: PlaylistsModel

    var body: some View {
        let isShown = playlists.isOnShelf(playlistID)
        Button(isShown ? "Remove from Made for You" : "Show in Made for You", systemImage: "wand.and.stars") {
            playlists.setOnShelf(!isShown, for: playlistID)
        }
    }
}
#endif
