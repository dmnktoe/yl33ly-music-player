#if os(iOS)
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct MadeForYouShelf: View {
    let session: AppModel.Session
    let covers: [String: [String]]
    let isPlaceholder: Bool
    let isCompact: Bool
    let margin: CGFloat

    @State private var showsAll = false

    private var playlists: PlaylistsModel { session.playlists }

    var body: some View {
        if playlists.hasShelfEntries {
            TimelineView(.everyMinute) { context in
                let entries = MixShelf.arrange(playlists.all, chosen: playlists.shelfChoices, at: context.date)
                VStack(alignment: .leading, spacing: Spacing.l) {
                    header(offersMore: entries.count > limit)
                    LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.m) {
                        ForEach(showsAll ? entries : Array(entries.prefix(limit))) { entry in
                            MixShelfCard(entry: entry, covers: covers[entry.id] ?? [], session: session, now: context.date)
                        }
                    }
                }
                .padding(.horizontal, margin)
            }
        } else if isPlaceholder, playlists.all.isEmpty {
            VStack(alignment: .leading, spacing: Spacing.l) {
                header(offersMore: false)
                LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.m) {
                    ForEach(0..<limit, id: \.self) { _ in
                        MixTile(title: Self.placeholderTitle, detail: Self.placeholderDetail, look: .artwork([]), covers: session.covers)
                    }
                }
            }
            .padding(.horizontal, margin)
        }
    }

    private func header(offersMore: Bool) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text("Made for You")
                .font(.title2.weight(.semibold))
                .tracking(-0.4)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: Spacing.m)
            if offersMore {
                Button(showsAll ? "Show Less" : "Show All") {
                    withAnimation(Motion.standard) { showsAll.toggle() }
                }
                .font(.subheadline)
                .buttonStyle(.borderless)
            }
        }
    }

    private var limit: Int { isCompact ? Self.compactLimit : Self.regularLimit }

    private var columns: [GridItem] {
        GridColumns.items(isCompact ? 2 : 4, spacing: Spacing.m)
    }

    private static let compactLimit = 6
    private static let regularLimit = 8
    private static let placeholderTitle = "Playlist"
    private static let placeholderDetail = "Updated today"
}

struct MixShelfCard: View {
    let entry: MixShelfEntry
    var covers: [String] = []
    let session: AppModel.Session
    let now: Date

    @Environment(Navigator.self) private var navigator: Navigator?
    @Environment(\.redactionReasons) private var redactionReasons

    private var playlists: PlaylistsModel { session.playlists }

    var body: some View {
        let playback = session.playback
        let ids = playlists.tracks(of: entry.id)
        let isCurrent = playback.isPlaying(from: ids)
        Menu {
            Button("Play", systemImage: "play") { playback.playInOrder(ids) }
            Button("Shuffle", systemImage: "shuffle") { playback.playShuffled(ids) }
            if entry.playlist.mix == nil {
                Divider()
                ShelfChoiceButton(playlistID: entry.id, playlists: playlists)
            }
        } label: {
            MixTile(title: entry.title, detail: detail(count: ids.count), look: look, covers: session.covers)
        } primaryAction: {
            navigator?.show(.playlist(entry.id))
        }
        .menuStyle(.button)
        .menuIndicator(.hidden)
        .buttonStyle(PressStyle())
        .overlay(alignment: .topTrailing) {
            if !ids.isEmpty, redactionReasons.isEmpty {
                CoverPlayButton(
                    isCurrent && playback.isPlaying ? String(localized: "Pause") : String(localized: "Play \(entry.title)"),
                    isPlaying: isCurrent && playback.isPlaying
                ) {
                    if isCurrent { playback.togglePlayPause() } else { playback.playInOrder(ids) }
                }
                .padding(Spacing.m)
            }
        }
    }

    private func detail(count: Int) -> String {
        entry.playlist.mix?.freshness(on: now)
            ?? Formats.count(count, one: String(localized: "song"), many: String(localized: "songs"))
    }

    private var look: MixTile.Look {
        if let mix = entry.playlist.mix { return .symbol(mix.systemImage, tint: mix.tint.color) }
        return .artwork(covers)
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
