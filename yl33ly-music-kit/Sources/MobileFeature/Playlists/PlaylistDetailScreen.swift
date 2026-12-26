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
    @State private var coverAccent: CoverAccent?
    @State private var washes: [Color] = []
    @State private var filter = TrackFacetFilter()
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
    private var shown: [Entry] { entries.filter { filter.includes($0.row) } }
    private var trackIDs: [String] { playlists.tracks(of: playlistID) }

    var body: some View {
        List {
            if !entries.isEmpty {
                Section {
                    header
                        .listRowInsets(EdgeInsets())
                        .listRowSeparator(.hidden)
                        .listRowBackground(Color.clear)
                    if !filter.facets.all.isEmpty, !editMode.isEditing {
                        TrackFacetBar(filter: filter)
                            .listRowInsets(EdgeInsets())
                            .listRowSeparator(.hidden)
                            .listRowBackground(Color.clear)
                    }
                }
                .listSectionSeparator(.hidden)
            }
            Section {
                if isEditable, filter.selection == nil {
                    rows
                        .onMove { offsets, destination in move(offsets, to: destination) }
                        .onDelete { offsets in remove(offsets) }
                } else {
                    rows
                }
            } footer: {
                if !entries.isEmpty {
                    ListFooter(tracks: shown.map(\.row))
                }
            }
            .listSectionSeparator(.hidden, edges: .bottom)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollEdgeEffectStyle(.soft, for: .top)
        .refreshable { await app.refreshAndWait() }
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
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
            await filter.update(entries.map(\.row), moodTags: session.moodTags)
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
        VStack(spacing: Spacing.l) {
            PlaylistArtwork(coverIDs: coverIDs, covers: session.covers)
                .clipShape(.rect(cornerRadius: Radius.artwork))
                .elevation(.artwork)
                .frame(maxWidth: Self.artworkWidth)
                .padding(.top, Spacing.s)
            DetailHeadline(title: title) {
                if summary?.mix != nil {
                    Label("Made for You", systemImage: "wand.and.stars")
                        .labelIconToTitleSpacing(Spacing.xs)
                        .fontWeight(.medium)
                        .foregroundStyle(.tint)
                }
                Text(verbatim: details)
                    .monospacedDigit()
            }
            PlayShuffleButtons(
                emphasis: .tinted(accentColor),
                isPlaying: playback.isPlaying(fromAnyOrderOf: shownTrackIDs) && playback.isPlaying,
                play: {
                    if playback.isPlaying(fromAnyOrderOf: shownTrackIDs) {
                        playback.togglePlayPause()
                    } else {
                        playback.playInOrder(shownTrackIDs)
                    }
                },
                shuffle: { playback.playShuffled(shownTrackIDs) }
            )
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, SmartListHeroMetrics.margin)
        .padding(.bottom, Spacing.l)
        .heroWash(washes)
        .tint(accentColor)
        .animation(Motion.standard, value: coverAccent)
        .task(id: accentCoverID) {
            guard let id = accentCoverID,
                  let image = try? await session.covers.image(id: id, size: .large) else { return }
            let accent = await CoverAccent.extract(from: image)
            guard !Task.isCancelled else { return }
            coverAccent = accent
        }
        .task(id: coverIDs) {
            let resolved = await loadWashes()
            guard !Task.isCancelled else { return }
            washes = resolved
        }
    }

    private var coverIDs: [String] { PlaylistArtwork.coverIDs(of: entries.lazy.map(\.row)) }

    private func loadWashes() async -> [Color] {
        let ids = coverIDs.count == Self.mosaicCovers ? coverIDs : Array(coverIDs.prefix(1))
        var images: [CGImage] = []
        for id in ids {
            if let image = try? await session.covers.image(id: id, size: ids.count > 1 ? .grid : .large) { images.append(image) }
        }
        return await CoverAccent.washes(from: images)
    }

    private static let mosaicCovers = 4

    private var accentCoverID: String? { entries.lazy.compactMap(\.row.coverArt).first }

    private var accentColor: Color {
        switch coverAccent {
        case .color(let color, _): color
        case .monochrome: Color.primary
        case nil: Palette.accent
        }
    }

    private var details: String {
        let shown = shown
        let seconds = shown.reduce(0) { $0 + $1.row.duration }
        var parts = [
            Formats.count(shown.count, one: String(localized: "song"), many: String(localized: "songs")),
            Formats.totalDuration(seconds: seconds),
        ]
        if let mix = summary?.mix { parts.append(mix.freshness()) }
        return parts.joined(separator: " · ")
    }

    private static let artworkWidth: CGFloat = 264

    private var playlistMenu: some View {
        Menu("More", systemImage: "ellipsis") {
            if !entries.isEmpty {
                Section {
                    Button("Play Next", systemImage: "text.line.first.and.arrowtriangle.forward") {
                        playback.playNext(shownTrackIDs)
                    }
                    Button("Play Last", systemImage: "text.line.last.and.arrowtriangle.forward") {
                        playback.enqueue(shownTrackIDs)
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
        if isEditing { filter.selection = nil }
        withAnimation { editMode = isEditing ? .active : .inactive }
    }

    private var rows: some DynamicViewContent {
        ForEach(shown) { entry in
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

    private var shownTrackIDs: [String] { shown.map { $0.row.id } }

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
        let index = shown.firstIndex { $0.position == entry.position }
        playback.play(trackIDs: shownTrackIDs, startAt: index)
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

