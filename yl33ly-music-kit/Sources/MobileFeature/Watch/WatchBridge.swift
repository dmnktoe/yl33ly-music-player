#if os(iOS)
import AudioEngine
import Foundation
import LibraryStore
import NavidromeKit
import Observation
import OSLog
import WatchConnectivity
import WatchLink
import yl33lyMusicCore

final class WatchBridge {
    static let shared = WatchBridge()

    private static let log = Logger(subsystem: AppProfile.bundleID, category: "Watch")

    private struct Observed {
        var account: WatchAccount?
        var player: WatchPlayer
        var source: LibrarySource?
    }

    private struct LibrarySource: Equatable {
        var serverID: String
        var revision: Int
        var playlists: [PlaylistsModel.Summary]
        var shelfChoices: Set<String>
        var stations: [InternetRadioStation]
    }

    private struct Content: Equatable {
        var account: WatchAccount?
        var player: WatchPlayer
        var library: WatchLibrary
    }

    private weak var app: AppModel?
    private var receiver: WatchSessionReceiver?
    private let epoch = Date().timeIntervalSinceReferenceDate
    private var serial = 0
    private var observed: Observed?
    private var sent: Content?
    private var library = WatchLibrary.empty
    private var librarySource: LibrarySource?
    private var builtServerID: String?
    private var libraryTask: Task<Void, Never>?
    private var stationsServerID: String?

    func start(app: AppModel) {
        guard receiver == nil, WCSession.isSupported() else { return }
        self.app = app
        let receiver = WatchSessionReceiver(
            onChange: { [weak self] in self?.publish(force: true) },
            onRequest: { [weak self] data in await self?.answer(data) ?? WatchBridge.encoded(.failed(.unreachable)) }
        )
        self.receiver = receiver
        let session = WCSession.default
        session.delegate = receiver
        session.activate()
        observe()
    }

    private var hasWatchApp: Bool {
        let session = WCSession.default
        return session.activationState == .activated && session.isPaired && session.isWatchAppInstalled
    }

    // MARK: - Publishing

    private func observe() {
        guard let app else { return }
        let observed = withObservationTracking {
            Self.read(app)
        } onChange: { [weak self] in
            Task { @MainActor in self?.observe() }
        }
        apply(observed)
    }

    private func apply(_ observed: Observed) {
        self.observed = observed
        updateLibrary(from: observed.source)
        publish()
    }

    private func publish(force: Bool = false) {
        guard let observed, hasWatchApp, app?.stage != .launching else { return }
        loadStationsIfNeeded()
        guard hasLibrary(for: observed) else { return }
        let content = Content(account: observed.account, player: observed.player, library: library)
        guard force || content != sent else { return }
        let snapshot = stamped(content)
        guard let data = WatchWire.encode(snapshot) else { return }
        let session = WCSession.default
        do {
            try session.updateApplicationContext([WatchWire.snapshotKey: data])
        } catch {
            Self.log.error("Watch state not stored: \(String(describing: error), privacy: .public)")
        }
        if session.isReachable {
            session.sendMessageData(data, replyHandler: nil, errorHandler: nil)
        }
    }

    private func hasLibrary(for observed: Observed) -> Bool {
        guard observed.account != nil else { return true }
        guard let source = observed.source else { return false }
        return builtServerID == source.serverID
    }

    private func stamped(_ content: Content) -> WatchSnapshot {
        serial += 1
        sent = content
        return WatchSnapshot(
            stamp: WatchStamp(epoch: epoch, serial: serial), account: content.account, player: content.player,
            library: content.library
        )
    }

    private func loadStationsIfNeeded() {
        guard let session = app?.session else { return }
        let serverID = session.library.location.serverID
        guard stationsServerID != serverID, !session.radio.hasLoadedStations else { return }
        stationsServerID = serverID
        let radio = session.radio
        Task { await radio.loadStations() }
    }

    private static func read(_ app: AppModel) -> Observed {
        guard let session = app.session else {
            return Observed(account: nil, player: .idle, source: nil)
        }
        let source = session.content.isLoaded
            ? LibrarySource(
                serverID: session.library.location.serverID, revision: session.content.revision,
                playlists: session.playlists.all, shelfChoices: session.playlists.shelfChoices,
                stations: session.radio.stations
            )
            : nil
        return Observed(account: WatchAccount(name: session.account.displayName), player: player(session), source: source)
    }

    private static func player(_ session: AppModel.Session) -> WatchPlayer {
        let playback = session.playback
        let radio = session.radio
        if let station = radio.station {
            let item = WatchNowPlaying(
                id: WatchNowPlaying.stationItemID(station.id), title: station.name,
                subtitle: radio.streamTitle ?? (radio.hasFailed ? radio.statusText : String(localized: "Internet Radio")),
                cover: radio.stationImage == nil ? nil : WatchNowPlaying.stationItemID(station.id), isLive: true
            )
            return WatchPlayer(
                item: item, status: status(radio.status), canGoBack: radio.canSwitchStations, canSkip: radio.canSwitchStations
            )
        }
        guard let track = playback.track else {
            return WatchPlayer(isShuffled: playback.isShuffled, repeatMode: repeatMode(playback.repeatMode))
        }
        let anchor = playback.positionAnchor
        let item = WatchNowPlaying(
            id: track.id, title: track.title, subtitle: track.artist, albumID: track.albumID, duration: playback.duration,
            cover: track.coverArt, isStarred: session.content.row(for: track.id)?.isStarred ?? track.isStarred
        )
        return WatchPlayer(
            item: item, status: status(playback.status),
            position: WatchPosition(seconds: anchor.position, date: anchor.date, rate: anchor.rate),
            isShuffled: playback.isShuffled, repeatMode: repeatMode(playback.repeatMode), canGoBack: true,
            canSkip: playback.nextEntry != nil, upcomingCount: playback.queue.upcoming.count
        )
    }

    private static func status(_ status: Playback.Status) -> WatchPlayer.Status {
        switch status {
        case .stopped: .stopped
        case .loading: .loading
        case .playing: .playing
        case .paused: .paused
        }
    }

    private static func status(_ status: RadioPlayer.Status) -> WatchPlayer.Status {
        switch status {
        case .stopped: .stopped
        case .loading: .loading
        case .playing: .playing
        case .paused: .paused
        }
    }

    private static func repeatMode(_ mode: Playback.Queue.RepeatMode) -> WatchPlayer.RepeatMode {
        switch mode {
        case .off: .off
        case .all: .all
        case .one: .one
        }
    }

    private static func repeatMode(_ mode: WatchPlayer.RepeatMode) -> Playback.Queue.RepeatMode {
        switch mode {
        case .off: .off
        case .all: .all
        case .one: .one
        }
    }

    // MARK: - Library

    private func updateLibrary(from source: LibrarySource?) {
        guard source != librarySource else { return }
        librarySource = source
        libraryTask?.cancel()
        guard let source else {
            library = .empty
            builtServerID = nil
            return
        }
        libraryTask = Task {
            try? await Task.sleep(for: Self.libraryDelay)
            guard !Task.isCancelled else { return }
            await buildLibrary(from: source)
            guard !Task.isCancelled else { return }
            publish()
        }
    }

    private func buildLibrary(from source: LibrarySource) async {
        guard let content = app?.session?.content else { return }
        let tracks = content.tracks
        let albums = content.albums
        let historyStart = content.historyStart
        let shelf = MixShelf.arrange(source.playlists, chosen: source.shelfChoices)
        let mixes = shelf.prefix(WatchLibrary.mixLimit).map { Self.item($0.playlist, title: $0.title, content: content) }
        let playlists = source.playlists.filter { $0.mix == nil }.prefix(WatchLibrary.playlistLimit)
            .map { Self.item($0, title: $0.name, content: content) }
        let stations = source.stations.filter { $0.streamURL != nil }.prefix(WatchLibrary.stationLimit)
            .map { WatchItem(id: $0.id, title: $0.name) }
        let picked = await Self.pick(tracks: tracks, albums: albums, since: historyStart)
        guard source == librarySource else { return }
        library = WatchLibrary(
            recentAlbums: picked.albums, mixes: mixes, playlists: playlists, stations: stations,
            smartLists: picked.smartLists
        )
        builtServerID = source.serverID
    }

    private static func item(_ playlist: PlaylistsModel.Summary, title: String, content: LibraryContent) -> WatchItem {
        let cover = playlist.trackIDs.prefix(coverSearchDepth).lazy.compactMap { content.row(for: $0)?.coverArt }.first
        return WatchItem(id: playlist.id, title: title, cover: cover, count: playlist.trackIDs.count)
    }

    @concurrent
    private nonisolated static func pick(
        tracks: [TrackRow], albums: [AlbumRow], since start: Date?
    ) async -> (albums: [WatchItem], smartLists: [WatchSmartListSummary]) {
        let albumsByID = Dictionary(albums.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let played = tracks.filter { ($0.lastPlayed ?? .distantPast) > start ?? .distantPast }
            .sorted { ($0.lastPlayed ?? .distantPast) > ($1.lastPlayed ?? .distantPast) }
        var seen = Set<String>()
        var recent: [WatchItem] = []
        for track in played {
            guard let id = track.albumID, seen.insert(id).inserted, let album = albumsByID[id] else { continue }
            recent.append(WatchItem(id: album.id, title: album.name, subtitle: album.artist, cover: album.coverArt))
            if recent.count == WatchLibrary.recentAlbumLimit { break }
        }
        let smartLists = [
            WatchSmartListSummary(list: .favorites, count: tracks.count(where: \.isStarred)),
            WatchSmartListSummary(list: .recentlyPlayed, count: min(played.count, BuiltInSmartListRules.recentLimit)),
            WatchSmartListSummary(
                list: .mostPlayed, count: min(tracks.count(where: { $0.playCount > 0 }), BuiltInSmartListRules.mostPlayedLimit)
            ),
            WatchSmartListSummary(
                list: .recentlyAdded, count: min(tracks.count(where: { $0.dateAdded != nil }), BuiltInSmartListRules.recentLimit)
            ),
            WatchSmartListSummary(list: .topRated, count: tracks.count(where: { $0.rating >= 4 })),
        ]
        return (recent, smartLists)
    }

    // MARK: - Requests

    private func answer(_ data: Data) async -> Data {
        guard let request = WatchWire.decode(WatchRequest.self, from: data) else {
            return Self.encoded(.failed(.outdated))
        }
        return Self.encoded(await reply(to: request))
    }

    private static func encoded(_ reply: WatchReply) -> Data {
        WatchWire.encode(reply) ?? Data()
    }

    private func reply(to request: WatchRequest) async -> WatchReply {
        guard let app else { return .failed(.unreachable) }
        await app.start()
        guard app.stage != .launching else { return .failed(.unreachable) }
        guard let session = await WidgetCommands.loadedSession(app) else { return .failed(.notSignedIn) }
        switch request {
        case .cover(let id, let pixels):
            return await cover(id: id, pixels: pixels, session: session)
        case .tracks(let collection):
            return trackList(collection, session: session).map(WatchReply.tracks) ?? .failed(.notFound)
        case .queue:
            return .queue(queue(session))
        case .refresh:
            return await current(app)
        case .togglePlayPause:
            await WidgetCommands.run(.togglePlayPause, app: app)
        case .next:
            await WidgetCommands.run(.next, app: app)
        case .previous:
            if session.radio.isActive {
                session.radio.playAdjacentStation(by: -1)
            } else {
                session.playback.previous()
            }
        case .setFavorite(let trackID, let isStarred):
            if let row = session.content.row(for: trackID), row.isStarred != isStarred {
                session.content.setStarred(isStarred, for: [trackID])
            }
        case .setShuffled(let isShuffled):
            session.playback.setShuffled(isShuffled)
        case .setRepeatMode(let mode):
            session.playback.setRepeatMode(Self.repeatMode(mode))
        case .play(let collection, let startAt, let shuffled):
            guard play(collection, startAt: startAt, shuffled: shuffled, session: session) else { return .failed(.notFound) }
        case .playStation(let id):
            if !session.radio.hasLoadedStations { await session.radio.loadStations() }
            guard let station = session.radio.stations.first(where: { $0.id == id }) else { return .failed(.notFound) }
            session.radio.play(station)
        case .jump(let entryID):
            session.playback.jump(to: entryID)
        }
        return await current(app)
    }

    private func current(_ app: AppModel) async -> WatchReply {
        var observed = Self.read(app)
        updateLibrary(from: observed.source)
        while !hasLibrary(for: observed) {
            guard let source = observed.source else { return .failed(.unreachable) }
            await buildLibrary(from: source)
            observed = Self.read(app)
            updateLibrary(from: observed.source)
        }
        self.observed = observed
        publish(force: true)
        return .snapshot(stamped(Content(account: observed.account, player: observed.player, library: library)))
    }

    private func play(_ collection: WatchCollection, startAt: Int?, shuffled: Bool, session: AppModel.Session) -> Bool {
        let playback = session.playback
        if case .album(let id) = collection, startAt == nil, !shuffled {
            guard !playback.albumTrackIDs(id).isEmpty else { return false }
            playback.continueListening(to: id)
            return true
        }
        let trackIDs = Self.trackIDs(of: collection, session: session)
        guard !trackIDs.isEmpty else { return false }
        if shuffled {
            playback.playShuffled(trackIDs)
        } else if let startAt, trackIDs.indices.contains(startAt) {
            playback.play(trackIDs: trackIDs, startAt: startAt)
        } else {
            playback.playInOrder(trackIDs)
        }
        return true
    }

    private static func trackIDs(of collection: WatchCollection, session: AppModel.Session) -> [String] {
        switch collection {
        case .album(let id):
            session.playback.albumTrackIDs(id)
        case .playlist(let id):
            session.content.rows(for: session.playlists.tracks(of: id)).map(\.id)
        case .smartList(let list):
            smartList(list).trackIDs(in: session.content.tracks, playedSince: session.content.historyStart)
        }
    }

    private static func smartList(_ list: WatchSmartList) -> SmartList {
        switch list {
        case .favorites: .favorites
        case .recentlyAdded: .recentlyAdded
        case .recentlyPlayed: .recentlyPlayed
        case .mostPlayed: .mostPlayed
        case .topRated: .topRated
        }
    }

    private func trackList(_ collection: WatchCollection, session: AppModel.Session) -> WatchTrackList? {
        let trackIDs = Self.trackIDs(of: collection, session: session)
        let rows = session.content.rows(for: trackIDs.prefix(WatchTrackList.limit))
        let tracks = rows.map(Self.track)
        switch collection {
        case .album(let id):
            guard let album = session.content.albums.first(where: { $0.id == id }) else { return nil }
            return WatchTrackList(
                collection: collection, title: album.name, subtitle: album.artist, cover: album.coverArt, tracks: tracks,
                total: trackIDs.count
            )
        case .playlist(let id):
            guard let playlist = session.playlists.all.first(where: { $0.id == id }) else { return nil }
            return WatchTrackList(
                collection: collection, title: playlist.name, subtitle: "", cover: rows.lazy.compactMap(\.coverArt).first,
                tracks: tracks, total: trackIDs.count
            )
        case .smartList(let list):
            return WatchTrackList(
                collection: collection, title: Self.smartList(list).title, subtitle: "",
                cover: rows.lazy.compactMap(\.coverArt).first, tracks: tracks, total: trackIDs.count
            )
        }
    }

    private static func track(_ row: TrackRow) -> WatchTrack {
        WatchTrack(
            id: row.id, title: row.title, artist: row.artist, duration: row.duration, cover: row.coverArt,
            isStarred: row.isStarred
        )
    }

    private func queue(_ session: AppModel.Session) -> WatchQueue {
        let playback = session.playback
        guard !session.radio.isActive else { return WatchQueue() }
        let content = session.content
        let current = playback.queue.current.flatMap { entry in
            playback.track.map { WatchQueueEntry(id: entry.id, track: Self.track($0)) }
        }
        let upcoming = playback.queue.upcoming
        let shown = upcoming.prefix(WatchQueue.limit).compactMap { entry in
            content.row(for: entry.trackID).map { WatchQueueEntry(id: entry.id, track: Self.track($0)) }
        }
        return WatchQueue(current: current, upcoming: shown, total: upcoming.count)
    }

    private func cover(id: String, pixels: Int, session: AppModel.Session) async -> WatchReply {
        let pixels = min(max(pixels, 1), WatchWire.maximumCoverPixels)
        let scaled: WidgetArtwork.Scaled?
        if id.hasPrefix(WatchNowPlaying.stationPrefix) {
            guard let station = session.radio.station, WatchNowPlaying.stationItemID(station.id) == id,
                  let image = session.radio.stationImage else { return .failed(.notFound) }
            scaled = await WidgetArtwork.scaled(image, pixels: pixels)
        } else {
            guard let data = try? await session.covers.data(id: id, size: .grid) else { return .failed(.notFound) }
            scaled = await WidgetArtwork.scaled(data, pixels: pixels)
        }
        guard let scaled else { return .failed(.notFound) }
        return .cover(WatchCoverImage(jpeg: scaled.jpeg, tint: scaled.tint))
    }

    private static let coverSearchDepth = 12
    private static let libraryDelay: Duration = .seconds(1)
}
#endif
