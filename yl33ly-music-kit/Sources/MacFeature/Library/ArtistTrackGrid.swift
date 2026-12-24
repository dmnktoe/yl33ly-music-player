#if os(macOS)
import DesignSystem
import LibraryStore
import SwiftUI
import Tokens
import yl33lyMusicCore

struct ArtistTrackGrid: View {
    let title: Text?
    let tracks: [TrackRow]
    let columns: [GridItem]
    let session: AppModel.Session
    let pages: LibraryPageStack
    var showsPlayCount = false

    var body: some View {
        VStack(alignment: .leading, spacing: Spacing.m) {
            if let title {
                title
                    .font(.title3.weight(.semibold))
            }
            if showsPlayCount {
                let split = (tracks.count + 1) / 2
                HStack(alignment: .top, spacing: Spacing.xl) {
                    rankedColumn(0..<split)
                    rankedColumn(split..<tracks.count)
                }
            } else {
                LazyVGrid(columns: columns, alignment: .leading, spacing: Spacing.xs) {
                    ForEach(tracks) { track in
                        ArtistTrackTile(track: track, session: session, pages: pages, showsPlayCount: false, rank: nil) {
                            play(track)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func rankedColumn(_ indices: Range<Int>) -> some View {
        VStack(alignment: .leading, spacing: Spacing.xs) {
            ForEach(indices, id: \.self) { index in
                let track = tracks[index]
                ArtistTrackTile(track: track, session: session, pages: pages, showsPlayCount: true, rank: index + 1) {
                    play(track)
                }
                .id(track.id)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func play(_ track: TrackRow) {
        let ids = tracks.map(\.id)
        guard let index = ids.firstIndex(of: track.id) else { return }
        session.playback.play(trackIDs: ids, startAt: index)
    }
}

private struct ArtistTrackTile: View {
    let track: TrackRow
    let session: AppModel.Session
    let pages: LibraryPageStack
    let showsPlayCount: Bool
    let rank: Int?
    let play: () -> Void

    @Environment(\.undoManager) private var undoManager
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hovered = false
    @FocusState private var focused: Bool

    private static let tileRadius: CGFloat = Radius.tile + 4

    private var isCurrent: Bool { session.playback.track?.id == track.id }
    private var showsActions: Bool { hovered || focused }
    private var isStarred: Bool {
        session.content.tracks.first(where: { $0.id == track.id })?.isStarred ?? track.isStarred
    }

    var body: some View {
        HStack(spacing: Spacing.s + 2) {
            if let rank {
                Text(rank.formatted())
                    .font(.subheadline)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .frame(width: 24, alignment: .trailing)
                    .accessibilityLabel(Text("Rank \(rank)"))
            }
            TrackLabel(
                track: track, covers: session.covers, isCurrent: isCurrent,
                openArtist: { pages.open(.artist($0.key)) }
            ) {
                if showsPlayCount {
                    Label(track.playCount.formatted(), systemImage: "play.fill")
                        .font(.subheadline)
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .frame(minWidth: 44, alignment: .trailing)
                        .help(Text("\(track.playCount) plays"))
                }
                favoriteButton
            }
            .albumNavigation { pages.open(.album($0)) }
            .artworkPlayback(isPlaying: session.playback.isPlaying, action: activate)
            .transformEnvironment(\.trackLabelStyle) { $0.showsFavorite = false }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(.rect)
            .onTapGesture(count: 2, perform: play)

            Menu {
                menuItems
            } label: {
                Image(systemName: "ellipsis")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 24, height: 24)
                    .background(.fill.tertiary, in: .circle)
                    .contentShape(.circle)
            }
            .menuStyle(.button)
            .buttonStyle(.plain)
            .menuIndicator(.hidden)
            .fixedSize()
            .pointerStyle(.link)
            .help(Text("More"))
            .accessibilityLabel(Text("More"))
            .opacity(showsActions ? 1 : 0)
            .allowsHitTesting(showsActions)
            .accessibilityHidden(!showsActions)
        }
        .padding(.horizontal, Spacing.xs)
        .padding(.vertical, Spacing.xxs)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: Self.tileRadius, style: .circular)
                .fill(.primary.opacity(showsActions ? 0.055 : 0))
        }
        .contentShape(.rect)
        .onHover { hovered = $0 }
        .animation(reduceMotion ? nil : .easeOut(duration: 0.14), value: showsActions)
        .focusable()
        .focused($focused)
        .focusEffectDisabled()
        .onKeyPress(.return) {
            play()
            return .handled
        }
        .accessibilityAction(named: Text("Play")) { play() }
        .overlay {
            FramedContextMenu(radius: Self.tileRadius) {
                NSHostingMenu(rootView: menuItems)
            }
        }
    }

    private var favoriteButton: some View {
        Button {
            session.content.setStarred(!isStarred, for: [track.id], undoManager: undoManager)
        } label: {
            Image(systemName: isStarred ? "heart.fill" : "heart")
                .font(.caption.weight(.medium))
                .foregroundStyle(isStarred ? AnyShapeStyle(Palette.favorite) : AnyShapeStyle(.secondary))
                .frame(width: 20, height: 24)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .pointerStyle(.link)
        .help(isStarred ? Text("Remove from Favorites") : Text("Add to Favorites"))
        .accessibilityLabel(isStarred ? Text("Remove from Favorites") : Text("Add to Favorites"))
        .opacity(isStarred || showsActions ? 1 : 0)
        .allowsHitTesting(isStarred || showsActions)
        .accessibilityHidden(!isStarred && !showsActions)
    }

    private var menuItems: some View {
        PageTrackMenu(rows: [track], session: session, pages: pages, providedUndoManager: undoManager) { play() }
            .labelStyle(.titleAndIcon)
    }

    private func activate() {
        if isCurrent {
            session.playback.togglePlayPause()
        } else {
            play()
        }
    }
}
#endif
