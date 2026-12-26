#if os(macOS)
import AppKit
import AudioEngine
import LibraryStore
import NavidromeKit
import Observation
import OSLog
import RemoteLink
import yl33lyMusicCore

@Observable
final class RemoteHost {
    static let shared = RemoteHost()

    private static let log = Logger(subsystem: AppProfile.bundleID, category: "Remote")

    private struct Observed: Equatable, Sendable {
        var identity: RemoteIdentity?
        var state: RemoteState
    }

    private final class Controller {
        let channel: RemoteChannel
        var isReady = false
        var levelsEnd: ContinuousClock.Instant?
        var task: Task<Void, Never>?

        init(channel: RemoteChannel) {
            self.channel = channel
        }
    }

    private(set) var hasController = false

    @ObservationIgnored private weak var app: AppModel?
    @ObservationIgnored private var watch: Task<Void, Never>?
    @ObservationIgnored private var observed: Observed?
    @ObservationIgnored private var identity: RemoteIdentity?
    @ObservationIgnored private var derived: (identity: RemoteIdentity, key: RemoteKey)?
    @ObservationIgnored private var isAsleep = false
    @ObservationIgnored private var sleepObservers: [any NSObjectProtocol] = []
    @ObservationIgnored private var setup: Task<Void, Never>?
    @ObservationIgnored private var listening: Task<Void, Never>?
    @ObservationIgnored private var listener: RemoteListener?
    @ObservationIgnored private var controllers: [Int: Controller] = [:]
    @ObservationIgnored private var lastControllerID = 0
    @ObservationIgnored private var levels: Task<Void, Never>?

    func start(app: AppModel) {
        guard self.app !== app else { return }
        self.app = app
        watch?.cancel()
        watch = Task { [weak self, weak app] in
            let changes = Observations { RemoteHost.read(app) }
            for await observed in changes {
                guard let self else { return }
                apply(observed)
            }
        }
        apply(Self.read(app))
        observeSleep()
    }

    func settingsChanged() {
        apply(Self.read(app))
    }

    // MARK: - Observing

    private static func read(_ app: AppModel?) -> Observed {
        guard let session = app?.session else { return Observed(identity: nil, state: .idle) }
        let isEnabled = AppProfile.defaults.bool(forKey: SettingsKey.remoteControl) && AppProfile.demoTrackCount == nil
        return Observed(identity: isEnabled ? session.remoteIdentity : nil, state: state(session))
    }

    private func apply(_ new: Observed) {
        let old = observed
        guard new != old else { return }
        observed = new
        configure()
        if new.state != old?.state { broadcast() }
    }

    private func observeSleep() {
        guard sleepObservers.isEmpty else { return }
        let center = NSWorkspace.shared.notificationCenter
        sleepObservers = [
            center.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { _ in
                MainActor.assumeIsolated { RemoteHost.shared.setAsleep(true) }
            },
            center.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { _ in
                MainActor.assumeIsolated { RemoteHost.shared.setAsleep(false) }
            },
        ]
    }

    private func setAsleep(_ isAsleep: Bool) {
        self.isAsleep = isAsleep
        configure()
    }

    // MARK: - Listening

    private func configure() {
        let wanted = isAsleep ? nil : observed?.identity
        guard wanted != identity else { return }
        identity = wanted
        stopListening()
        guard let wanted else { return }
        setup = Task { [weak self] in
            let key = await self?.key(for: wanted)
            guard let key, !Task.isCancelled else { return }
            self?.listen(key: key)
        }
    }

    private func key(for identity: RemoteIdentity) async -> RemoteKey? {
        if let derived, derived.identity == identity { return derived.key }
        guard let key = await RemoteKey.derive(account: identity.account, secret: identity.secret) else {
            Self.log.error("No key for the remote control could be derived")
            return nil
        }
        derived = (identity, key)
        return key
    }

    private func listen(key: RemoteKey) {
        let listener: RemoteListener
        do {
            listener = try RemoteListener(key: key)
        } catch {
            Self.log.error("Remote control couldn't start: \(String(describing: error), privacy: .public)")
            retry(key: key)
            return
        }
        self.listener = listener
        listening = Task { [weak self] in
            for await event in listener.events {
                guard let self, self.listener === listener else { return }
                switch event {
                case .ready:
                    Self.log.info("Remote control is available on the local network")
                case .channel(let channel):
                    accept(channel)
                case .failed:
                    Self.log.error("Remote control stopped listening")
                    stopListening()
                    retry(key: key)
                }
            }
        }
        listener.start()
    }

    private func retry(key: RemoteKey) {
        setup = Task { [weak self] in
            try? await Task.sleep(for: Self.retryDelay)
            guard !Task.isCancelled else { return }
            self?.listen(key: key)
        }
    }

    private func stopListening() {
        setup?.cancel()
        setup = nil
        listening?.cancel()
        listening = nil
        listener?.cancel()
        listener = nil
        for controller in controllers.values {
            controller.task?.cancel()
            controller.channel.close()
        }
        controllers = [:]
        updatePresence()
    }

    // MARK: - Controllers

    func accept(_ channel: RemoteChannel) {
        let pending = controllers.filter { !$0.value.isReady }.keys
        if pending.count >= Self.pendingLimit, let oldest = pending.min() { drop(oldest) }
        lastControllerID += 1
        let id = lastControllerID
        let controller = Controller(channel: channel)
        controllers[id] = controller
        controller.task = Task { [weak self] in
            for await event in channel.events {
                guard let self else { return }
                switch event {
                case .ready:
                    guard controllers.values.count(where: \.isReady) < Self.controllerLimit else {
                        channel.close()
                        break
                    }
                    controller.isReady = true
                    updatePresence()
                    channel.send(.player(current()))
                case .message(.request(let requestID, let command)):
                    channel.send(.reply(id: requestID, reply: reply(to: command)))
                case .message(.followLevels):
                    controller.levelsEnd = .now + RemoteLevels.lease
                    sendLevels()
                case .message, .closed:
                    break
                }
            }
            guard let self, self.controllers[id] === controller else { return }
            controllers[id] = nil
            updatePresence()
        }
        channel.start()
        Task { [weak self] in
            try? await Task.sleep(for: Self.handshakeLimit)
            guard let self, self.controllers[id] === controller, !controller.isReady else { return }
            channel.close()
        }
    }

    private func drop(_ id: Int) {
        guard let controller = controllers.removeValue(forKey: id) else { return }
        controller.task?.cancel()
        controller.channel.close()
    }

    private func updatePresence() {
        let isPresent = controllers.values.contains(where: \.isReady)
        if hasController != isPresent { hasController = isPresent }
    }

    private func current() -> RemotePlayer {
        Self.read(app).state.player(at: Date())
    }

    private func broadcast() {
        guard let state = observed?.state else { return }
        let player = state.player(at: Date())
        for controller in controllers.values where controller.isReady {
            controller.channel.send(.player(player))
        }
    }

    private func sendLevels() {
        guard levels == nil else { return }
        levels = Task { [weak self] in
            while let self, sendCurrentLevels() {
                try? await Task.sleep(for: RemoteLevels.interval)
            }
            self?.levels = nil
        }
    }

    private func sendCurrentLevels() -> Bool {
        let now = ContinuousClock.now
        let followers = controllers.values.filter { controller in
            controller.isReady && controller.levelsEnd.map { $0 > now } == true
        }
        guard !followers.isEmpty else { return false }
        guard let session = app?.session else { return true }
        let spectrum = session.radio.isActive ? session.radio.spectrum : session.playback.spectrum
        if let current = spectrum.levels() {
            let message = RemoteMessage.levels(RemoteLevels(current))
            for follower in followers { follower.channel.send(message) }
        }
        return true
    }

    // MARK: - Requests

    private func reply(to command: RemoteCommand) -> RemoteReply {
        guard let session = app?.session else { return .failed(.notSignedIn) }
        let playback = session.playback
        let radio = session.radio
        switch command {
        case .refresh:
            break
        case .setPlaying(let isPlaying):
            if radio.isActive {
                if radio.isPlaying != isPlaying { radio.togglePlayPause() }
            } else if isPlaying {
                playback.resume()
            } else {
                playback.pause()
            }
        case .next:
            if radio.isActive {
                radio.playAdjacentStation(by: 1)
            } else {
                playback.next()
            }
        case .previous:
            if radio.isActive {
                radio.playAdjacentStation(by: -1)
            } else {
                playback.previous()
            }
        case .seek(let seconds):
            if !radio.isActive { playback.seek(to: seconds) }
        case .setVolume(let volume):
            playback.setVolume(volume)
        case .setShuffled(let isShuffled):
            playback.setShuffled(isShuffled)
        case .setRepeatMode(let mode):
            playback.setRepeatMode(Self.repeatMode(mode))
        case .setFavorite(let trackID, let isStarred):
            if let row = session.content.row(for: trackID), row.isStarred != isStarred {
                session.content.setStarred(isStarred, for: [trackID])
            }
        case .jump(let entryID):
            playback.jump(to: entryID)
        case .play(let handoff):
            guard let kept = handoff.keeping({ session.content.row(for: $0) != nil }) else { return .failed(.notFound) }
            playback.play(trackIDs: kept.trackIDs, startAt: kept.index, position: kept.seconds)
        case .queue:
            return .queue(Self.queue(session))
        case .handoff:
            let order = playback.queue.order.map(\.trackID)
            guard !radio.isActive, playback.track != nil,
                  let handoff = RemoteHandoff(order: order, index: playback.queue.currentIndex, seconds: playback.position(at: Date()))
            else { return .failed(.notFound) }
            return .handoff(handoff)
        }
        return .player(current())
    }

    // MARK: - State

    private static func state(_ session: AppModel.Session) -> RemoteState {
        let playback = session.playback
        let radio = session.radio
        if let station = radio.station {
            let track = RemoteTrack(
                id: stationPrefix + station.id, title: station.name, artist: radio.streamTitle ?? "", isLive: true
            )
            let player = RemotePlayer(
                track: track, status: status(radio.status), volume: playback.volume,
                canGoBack: radio.canSwitchStations, canSkip: radio.canSwitchStations
            )
            return RemoteState(player: player, date: RemoteState.idle.date)
        }
        guard let track = playback.track else {
            let player = RemotePlayer(
                volume: playback.volume, isShuffled: playback.isShuffled, repeatMode: repeatMode(playback.repeatMode)
            )
            return RemoteState(player: player, date: RemoteState.idle.date)
        }
        let anchor = playback.positionAnchor
        var item = Self.track(track)
        item.duration = playback.duration
        item.isStarred = session.content.row(for: track.id)?.isStarred ?? track.isStarred
        let player = RemotePlayer(
            track: item, entryID: playback.queue.current?.id, status: status(playback.status),
            seconds: anchor.position, rate: anchor.rate, volume: playback.volume, isShuffled: playback.isShuffled,
            repeatMode: repeatMode(playback.repeatMode), canGoBack: true, canSkip: playback.nextEntry != nil,
            upcomingCount: playback.queue.upcoming.count
        )
        return RemoteState(player: player, date: anchor.date)
    }

    private static func queue(_ session: AppModel.Session) -> RemoteQueue {
        let playback = session.playback
        guard !session.radio.isActive else { return RemoteQueue() }
        let content = session.content
        let current = playback.queue.current.flatMap { entry in
            playback.track.map { RemoteQueueEntry(id: entry.id, track: track($0)) }
        }
        let upcoming = playback.queue.upcoming
        let shown = upcoming.prefix(RemoteQueue.limit).compactMap { entry in
            content.row(for: entry.trackID).map { RemoteQueueEntry(id: entry.id, track: track($0)) }
        }
        return RemoteQueue(current: current, upcoming: shown, total: upcoming.count)
    }

    private static func track(_ row: TrackRow) -> RemoteTrack {
        RemoteTrack(
            id: row.id, title: row.title, artist: row.artist, albumID: row.albumID, duration: Double(row.duration),
            cover: row.coverArt, isStarred: row.isStarred
        )
    }

    private static func status(_ status: Playback.Status) -> RemotePlayer.Status {
        switch status {
        case .stopped: .stopped
        case .loading: .loading
        case .playing: .playing
        case .paused: .paused
        }
    }

    private static func status(_ status: RadioPlayer.Status) -> RemotePlayer.Status {
        switch status {
        case .stopped: .stopped
        case .loading: .loading
        case .playing: .playing
        case .paused: .paused
        }
    }

    private static func repeatMode(_ mode: Playback.Queue.RepeatMode) -> RemotePlayer.RepeatMode {
        switch mode {
        case .off: .off
        case .all: .all
        case .one: .one
        }
    }

    private static func repeatMode(_ mode: RemotePlayer.RepeatMode) -> Playback.Queue.RepeatMode {
        switch mode {
        case .off: .off
        case .all: .all
        case .one: .one
        }
    }

    private static let stationPrefix = "station-"
    private static let controllerLimit = 8
    private static let pendingLimit = 8
    private static let retryDelay: Duration = .seconds(10)
    private static let handshakeLimit: Duration = .seconds(10)
}
#endif
