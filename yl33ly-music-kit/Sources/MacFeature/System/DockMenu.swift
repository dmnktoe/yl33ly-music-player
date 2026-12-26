#if os(macOS)
import AppKit
import LibraryStore
import yl33lyMusicCore
import Tokens

nonisolated struct DockControls: Equatable {
    var isRadio: Bool
    var isPlaying: Bool
    var canSkip: Bool

    static func make(
        isRadio: Bool, isRadioPlaying: Bool, canSwitchStations: Bool, isLibraryPlaying: Bool, hasTrack: Bool
    ) -> DockControls {
        DockControls(
            isRadio: isRadio, isPlaying: isRadio ? isRadioPlaying : isLibraryPlaying,
            canSkip: isRadio ? canSwitchStations : hasTrack
        )
    }
}

enum DockMenu {
    static func make(session: AppModel.Session) -> NSMenu {
        let playback = session.playback
        let radio = session.radio
        let controls = DockControls.make(
            isRadio: radio.isActive, isRadioPlaying: radio.isPlaying, canSwitchStations: radio.canSwitchStations,
            isLibraryPlaying: playback.isPlaying, hasTrack: playback.track != nil
        )
        let track = controls.isRadio ? nil : playback.track
        let menu = NSMenu()
        menu.autoenablesItems = false

        if let track {
            menu.addItem(nowPlaying(track, covers: session.covers))
            let detail = [track.artist, track.album].filter { !$0.isEmpty }.joined(separator: " — ")
            if !detail.isEmpty {
                let item = NSMenuItem(title: detail, action: nil, keyEquivalent: "")
                item.isEnabled = false
                menu.addItem(item)
            }
            menu.addItem(.separator())
        }

        let playTitle = controls.isPlaying ? String(localized: "Pause") : String(localized: "Play")
        menu.addItem(ActionMenuItem(playTitle, systemImage: controls.isPlaying ? "pause.fill" : "play.fill") {
            session.togglePlayback()
        })
        let nextTitle = controls.isRadio ? String(localized: "Next Station") : String(localized: "Next")
        let next = ActionMenuItem(nextTitle, systemImage: "forward.fill") {
            if radio.isActive { radio.playAdjacentStation(by: 1) } else { playback.next() }
        }
        let previousTitle = controls.isRadio ? String(localized: "Previous Station") : String(localized: "Previous")
        let previous = ActionMenuItem(previousTitle, systemImage: "backward.fill") {
            if radio.isActive { radio.playAdjacentStation(by: -1) } else { playback.previous() }
        }
        next.isEnabled = controls.canSkip
        previous.isEnabled = controls.canSkip
        menu.addItem(next)
        menu.addItem(previous)
        menu.addItem(.separator())

        let favorite = ActionMenuItem(String(localized: "Favorite"), systemImage: TrackMenuIcon.favorite) {
            guard let track else { return }
            session.content.setStarred(!track.isStarred, for: [track.id])
        }
        favorite.state = track?.isStarred == true ? .on : .off
        favorite.isEnabled = track != nil
        menu.addItem(favorite)

        let shuffle = ActionMenuItem(String(localized: "Shuffle"), systemImage: "shuffle") {
            playback.setShuffled(!playback.isShuffled)
        }
        shuffle.state = playback.isShuffled ? .on : .off
        menu.addItem(shuffle)
        menu.addItem(repeatItem(playback))

        let albums = HomeShelves.latestAlbums(
            tracks: session.content.tracks, albums: session.content.albums, since: session.content.historyStart,
            resuming: playback.resumePoint, limit: recentLimit
        )
        if !albums.isEmpty {
            menu.addItem(.separator())
            menu.addItem(recentItem(albums, session: session))
        }

        menu.addItem(.separator())
        let state = WindowState.shared
        let miniTitle = state.miniPlayerIsOpen ? String(localized: "Hide MiniPlayer") : String(localized: "Show MiniPlayer")
        menu.addItem(ActionMenuItem(miniTitle, systemImage: "pip") {
            if state.miniPlayerIsOpen {
                state.closeMiniPlayer()
            } else {
                state.openMiniPlayer?()
            }
        })
        return menu
    }

    private static func nowPlaying(_ track: TrackRow, covers: CoverArtCache) -> NSMenuItem {
        let item = ActionMenuItem(track.title) {
            if let albumID = track.albumID { WindowState.shared.requestedPage = .album(albumID) }
            WindowState.shared.openMainWindow?()
            NSApp.activate()
        }
        item.image = artwork(track.coverArt, covers: covers, side: titleCover)
        return item
    }

    private static func repeatItem(_ playback: Playback) -> NSMenuItem {
        let item = NSMenuItem(title: String(localized: "Repeat"), action: nil, keyEquivalent: "")
        item.setMenuSymbol("repeat")
        let menu = NSMenu()
        menu.autoenablesItems = false
        let modes: [(Playback.Queue.RepeatMode, String)] = [
            (.off, String(localized: "Off")), (.all, String(localized: "All")), (.one, String(localized: "One")),
        ]
        for (mode, title) in modes {
            let choice = ActionMenuItem(title) { playback.setRepeatMode(mode) }
            choice.state = playback.repeatMode == mode ? .on : .off
            menu.addItem(choice)
        }
        item.submenu = menu
        return item
    }

    private static func recentItem(_ albums: [AlbumRow], session: AppModel.Session) -> NSMenuItem {
        let item = NSMenuItem(title: String(localized: "Recently Played"), action: nil, keyEquivalent: "")
        item.setMenuSymbol("clock")
        let menu = NSMenu()
        menu.autoenablesItems = false
        for album in albums {
            let title = album.artist.isEmpty ? album.name : "\(album.name) — \(album.artist)"
            let choice = ActionMenuItem(title) { session.playback.continueListening(to: album.id) }
            choice.image = artwork(album.coverArt, covers: session.covers, side: listCover)
            menu.addItem(choice)
        }
        item.submenu = menu
        return item
    }

    private static func artwork(_ id: String?, covers: CoverArtCache, side: CGFloat) -> NSImage? {
        guard let id, let cover = covers.cachedImage(id: id, size: .thumbnail) else { return nil }
        let size = NSSize(width: side, height: side)
        return NSImage(size: size, flipped: false) { rect in
            NSBezierPath(roundedRect: rect, xRadius: Spacing.xs, yRadius: Spacing.xs).addClip()
            NSImage(cgImage: cover, size: size).draw(in: rect)
            return true
        }
    }

    private static let recentLimit = 6
    private static let titleCover: CGFloat = 32
    private static let listCover: CGFloat = 20
}
#endif
