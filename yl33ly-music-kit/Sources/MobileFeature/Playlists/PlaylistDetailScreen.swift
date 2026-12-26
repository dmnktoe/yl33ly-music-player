#if os(iOS)
import DesignSystem
import LibraryStore
import yl33lyMusicCore
import SwiftUI
import Tokens

struct PlaylistDetailScreen: View {
    let session: AppModel.Session
    let playlistID: String

    @Environment(AppModel.self) private var app
    @Environment(\.dismiss) private var dismiss
    @State private var entries: [Entry] = []
    @State private var editMode = EditMode.inactive
    @State private var heroFrame = PlaylistHeroFrame()
    @State private var isRenaming = false
    @State private var newName = ""

    private struct Entry: Identifiable {
        let position: Int
        let row: TrackRow

        var id: Int { position }
    }

    private struct Inputs: Equatable {
        var revision: Int
        var trackIDs: [String]
    }

    private var playlists: PlaylistsModel { session.playlists }
    private var playback: Playback { session.playback }
    private var summary: PlaylistsModel.Summary? { playlists.all.first { $0.id == playlistID } }
    private var isEditable: Bool { summary?.isReadOnly == false && summary?.mix == nil }
    private var trackIDs: [String] { playlists.tracks(of: playlistID) }

    var body: some View {
        List {
            if !entries.isEmpty {
                Section {
                    header
                        .listRowInsets(EdgeInsets())
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                }
                .listSectionSeparator(.hidden)
            }
            Section {
                if isEditable {
                    rows
                        .onMove { offsets, destination in move(offsets, to: destination) }
                        .onDelete { offsets in remove(offsets) }
                } else {
                    rows
                }
            } footer: {
                if !entries.isEmpty {
                    ListFooter(tracks: entries.map(\.row))
                }
            }
            .listSectionSeparator(.hidden, edges: .bottom)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .refreshable { await app.refreshAndWait() }
        .playlistHeroBar(title: title, hasHero: !entries.isEmpty, frame: $heroFrame)
        .environment(\.editMode, $editMode)
        .toolbar {
            if editMode.isEditing {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done", systemImage: "checkmark", role: .confirm) { setEditing(false) }
                }
            } else {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    if !entries.isEmpty {
                        downloadButton
                    }
                    if isEditable || !entries.isEmpty {
                        playlistMenu
                    }
                }
            }
        }
        .task(id: Inputs(revision: session.content.revision, trackIDs: trackIDs)) {
            entries = makeEntries()
        }
        .overlay {
            if entries.isEmpty {
                ContentUnavailableView(
                    "No Songs", systemImage: "music.note.list",
                    description: Text(emptyNote)
                )
            }
        }
        .onChange(of: isEditable && !entries.isEmpty) { _, canEdit in
            if !canEdit { setEditing(false) }
        }
        .onChange(of: summary == nil) { _, isGone in
            if isGone { dismiss() }
        }
        .alert("Playlist Name", isPresented: $isRenaming) {
            TextField("Name", text: $newName)
            Button("Save") { playlists.rename(playlistID, to: newName) }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var title: String {
        guard let summary else { return String(localized: "Playlist") }
        guard summary.mix != nil else { return summary.name }
        return MixShelf.arrange(playlists.all).first { $0.id == playlistID }?.title ?? summary.name
    }

    private var header: some View {
        PlaylistHero(
            title: title,
            badge: summary?.mix == nil ? nil : PlaylistHero.Badge(title: "Made for You", systemImage: "wand.and.stars"),
            details: details, coverIDs: PlaylistArtwork.coverIDs(of: entries.lazy.map(\.row)),
            trackIDs: entryTrackIDs, session: session, frame: heroFrame
        )
    }

    private var details: String {
        let seconds = entries.reduce(0) { $0 + $1.row.duration }
        var parts = [
            Formats.count(entries.count, one: String(localized: "song"), many: String(localized: "songs")),
            Formats.totalDuration(seconds: seconds),
        ]
        if let mix = summary?.mix { parts.append(mix.freshness()) }
        return parts.joined(separator: " · ")
    }

    private var playlistMenu: some View {
        Menu("More", systemImage: "ellipsis") {
            if !entries.isEmpty {
                Section {
                    Button("Play Next", systemImage: "text.line.first.and.arrowtriangle.forward") {
                        playback.playNext(entryTrackIDs)
                    }
                    Button("Play Last", systemImage: "text.line.last.and.arrowtriangle.forward") {
                        playback.enqueue(entryTrackIDs)
                    }
                }
            }
            if isEditable {
                Section {
                    if !entries.isEmpty {
                        Button("Edit Songs", systemImage: "line.3.horizontal") { setEditing(true) }
                    }
                    Button("Rename", systemImage: "pencil") {
                        newName = title
                        isRenaming = true
                    }
                }
            }
        }
    }

    private func setEditing(_ isEditing: Bool) {
        withAnimation { editMode = isEditing ? .active : .inactive }
    }

    private var rows: some DynamicViewContent {
        ForEach(entries) { entry in
            Button {
                play(from: entry)
            } label: {
                TrackRowView(track: entry.row, session: session)
            }
            .buttonStyle(.plain)
            .trackActions(entry.row, session: session, remove: isEditable ? { remove(entry) } : nil)
            .listRowBackground(Color.clear)
        }
    }

    private var entryTrackIDs: [String] { entries.map { $0.row.id } }

    private var downloadButton: some View {
        KeepOfflineButton(
            isKept: session.downloads.isKept(playlist: playlistID), trackIDs: entries.map { $0.row.id }, downloads: session.downloads
        ) { kept in
            session.downloads.setKept(kept, playlist: playlistID)
        }
    }

    private var emptyNote: String {
        isEditable
            ? String(localized: "Add songs with “Add to Playlist” in their menu.")
            : String(localized: "This playlist is empty.")
    }

    private func makeEntries() -> [Entry] {
        let content = session.content
        var result: [Entry] = []
        for (position, id) in trackIDs.enumerated() {
            if let row = content.row(for: id) {
                result.append(Entry(position: position, row: row))
            }
        }
        return result
    }

    private func play(from entry: Entry) {
        let index = entries.firstIndex { $0.position == entry.position }
        playback.play(trackIDs: entryTrackIDs, startAt: index)
    }

    private func move(_ offsets: IndexSet, to destination: Int) {
        let ids = trackIDs
        let target = destination < entries.count ? entries[destination].position : ids.count
        let reordered = PlaylistOrder.moving(offsets.map { entries[$0].position }, before: target, in: ids)
        playlists.setTracks(reordered, for: playlistID)
    }

    private func remove(_ entry: Entry) {
        playlists.setTracks(PlaylistOrder.removing([entry.position], from: trackIDs), for: playlistID)
    }

    private func remove(_ offsets: IndexSet) {
        let remaining = PlaylistOrder.removing(offsets.map { entries[$0].position }, from: trackIDs)
        playlists.setTracks(remaining, for: playlistID)
    }
}
#endif

