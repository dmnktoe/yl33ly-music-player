#if os(macOS)
import AppKit
import DesignSystem
import LibraryStore
import SwiftUI
import Tokens
import yl33lyMusicCore

struct ArtistTrackGrid: View {
    let title: Text
    let tracks: [TrackRow]
    let columns: [GridItem]
    let session: AppModel.Session
    let pages: LibraryPageStack

    @Environment(\.undoManager) private var undoManager
    @Environment(\.controlActiveState) private var controlActiveState
    @State private var selection = Set<TrackRow.ID>()
    @State private var anchor: TrackRow.ID?
    @FocusState private var focusedTrack: TrackRow.ID?

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            title
                .font(.title3.weight(.semibold))
            LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.xs) {
                ForEach(tracks) { track in
                    row(track)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .onChange(of: tracks.map(\.id)) { _, ids in
            selection.formIntersection(ids)
            if let anchor, !ids.contains(anchor) { self.anchor = nil }
        }
        .onChange(of: focusedTrack) { _, focused in
            if focused == nil {
                selection.removeAll()
                anchor = nil
            }
        }
    }

    private func row(_ track: TrackRow) -> some View {
        let selected = selection.contains(track.id)
        let active = selected && focusedTrack != nil && controlActiveState == .key
        return TrackLabel(
            track: track, covers: session.covers, isCurrent: session.playback.track?.id == track.id,
            openArtist: { pages.open(.artist($0.key)) }
        )
        .albumNavigation { pages.open(.album($0)) }
        .rowSelection(selected)
        .foregroundStyle(active ? Color(nsColor: .alternateSelectedControlTextColor) : Color.primary)
        .padding(.horizontal, Spacing.xs)
        .padding(.vertical, Spacing.xxs)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: Radius.tile)
                .fill(selected ? Color(nsColor: active ? .selectedContentBackgroundColor : .unemphasizedSelectedContentBackgroundColor) : .clear)
        }
        .contentShape(.rect)
        .onTapGesture(count: 2) {
            select(track.id, modifiers: [])
            play(selection)
        }
        .onTapGesture {
            select(track.id, modifiers: NSApp.currentEvent?.modifierFlags ?? [])
        }
        .focusable()
        .focused($focusedTrack, equals: track.id)
        .focusEffectDisabled()
        .onKeyPress(.return) {
            if !selection.contains(track.id) { select(track.id, modifiers: []) }
            play(selection)
            return .handled
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
        .accessibilityAction(named: Text("Play")) { play([track.id]) }
        .overlay {
            FramedContextMenu(radius: Radius.tile) {
                if !selection.contains(track.id) { select(track.id, modifiers: []) }
                focusedTrack = track.id
                let ids = selection
                return NSHostingMenu(rootView:
                    PageTrackMenu(rows: tracks.filter { ids.contains($0.id) }, session: session, pages: pages, providedUndoManager: undoManager) {
                        play(ids)
                    }
                    .labelStyle(.titleAndIcon)
                )
            }
        }
    }

    private func select(_ id: TrackRow.ID, modifiers: NSEvent.ModifierFlags) {
        focusedTrack = id
        let ids = tracks.map(\.id)
        if modifiers.contains(.shift), let anchor,
           let first = ids.firstIndex(of: anchor), let last = ids.firstIndex(of: id) {
            let range = Set(ids[min(first, last)...max(first, last)])
            if modifiers.contains(.command) {
                selection.formUnion(range)
            } else {
                selection = range
            }
        } else if modifiers.contains(.command) {
            if selection.contains(id) { selection.remove(id) } else { selection.insert(id) }
            anchor = id
        } else {
            selection = [id]
            anchor = id
        }
    }

    private func play(_ selection: Set<TrackRow.ID>) {
        let ids = tracks.map(\.id)
        let chosen = ids.filter { selection.contains($0) }
        if chosen.count == 1, let index = ids.firstIndex(of: chosen[0]) {
            session.playback.play(trackIDs: ids, startAt: index)
        } else if !chosen.isEmpty {
            session.playback.play(trackIDs: chosen, startAt: 0)
        }
    }
}
#endif
