#if os(iOS)
import Foundation
import Observation
import RemoteLink
import yl33lyMusicCore

@Observable
final class RemoteControl {
    static let shared = RemoteControl()

    private struct Observed: Equatable, Sendable {
        var identity: RemoteIdentity?
        var isLocalPlaying: Bool
    }

    private(set) var devices: [RemoteDevice] = []
    private var selectedID: String?

    var active: RemoteDevice? {
        guard let selectedID else { return nil }
        return devices.first { $0.id == selectedID }
    }

    @ObservationIgnored private weak var app: AppModel?
    @ObservationIgnored private var watch: Task<Void, Never>?
    @ObservationIgnored private var observed: Observed?
    @ObservationIgnored private var foregroundScenes: Set<UUID> = []
    @ObservationIgnored private var identity: RemoteIdentity?
    @ObservationIgnored private var derived: (identity: RemoteIdentity, key: RemoteKey)?
    @ObservationIgnored private var key: RemoteKey?
    @ObservationIgnored private var search: Task<Void, Never>?
    @ObservationIgnored private var expiry: Task<Void, Never>?
    @ObservationIgnored private var browser: RemoteBrowser?
    @ObservationIgnored private var hosts: [RemoteBrowser.Host] = []
    @ObservationIgnored private var links: [String: RemoteDevice] = [:]
    @ObservationIgnored private var attempts: [String: Int] = [:]
    @ObservationIgnored private var declined: Set<String> = []

    func start(app: AppModel) {
        guard self.app !== app else { return }
        self.app = app
        watch?.cancel()
        watch = Task { [weak self, weak app] in
            let changes = Observations { RemoteControl.read(app) }
            for await observed in changes {
                guard let self else { return }
                apply(observed)
            }
        }
        apply(Self.read(app))
    }

    func settingsChanged() {
        apply(Self.read(app))
    }

    private var isForeground: Bool { !foregroundScenes.isEmpty }

    func setForeground(_ isForeground: Bool, scene: UUID) {
        let wasForeground = self.isForeground
        if isForeground {
            foregroundScenes.insert(scene)
        } else {
            foregroundScenes.remove(scene)
        }
        guard wasForeground != self.isForeground else { return }
        if self.isForeground { declined = [] }
        configure()
    }

    // MARK: - Choosing a Device

    func select(_ device: RemoteDevice) {
        declined.remove(device.id)
        selectedID = device.id
    }

    func showLocal() {
        if let selectedID { declined.insert(selectedID) }
        selectedID = nil
    }

    func moveHere(from device: RemoteDevice, session: AppModel.Session) async -> Bool {
        guard case .handoff(let handoff) = await device.perform(.handoff),
              let kept = handoff.keeping({ session.content.row(for: $0) != nil }) else { return false }
        session.playback.play(trackIDs: kept.trackIDs, startAt: kept.index, position: kept.seconds)
        selectedID = nil
        await device.perform(.setPlaying(false))
        return true
    }

    func move(to device: RemoteDevice, session: AppModel.Session) async -> Bool {
        let playback = session.playback
        let order = playback.queue.order.map(\.trackID)
        guard session.radio.station == nil, playback.track != nil,
              let handoff = RemoteHandoff(order: order, index: playback.queue.currentIndex, seconds: playback.position(at: Date())),
              case .player = await device.perform(.play(handoff)) else { return false }
        playback.pause()
        select(device)
        return true
    }

    // MARK: - Observing

    private static func read(_ app: AppModel?) -> Observed {
        guard let session = app?.session else { return Observed(identity: nil, isLocalPlaying: false) }
        let isEnabled = AppProfile.defaults.bool(forKey: SettingsKey.remoteControl) && AppProfile.demoTrackCount == nil
        return Observed(
            identity: isEnabled ? session.remoteIdentity : nil,
            isLocalPlaying: session.playback.isPlaying || session.radio.isPlaying
        )
    }

    private func apply(_ new: Observed) {
        let old = observed
        guard new != old else { return }
        observed = new
        if new.identity != old?.identity {
            selectedID = nil
            declined = []
        }
        if new.isLocalPlaying, old?.isLocalPlaying != true {
            selectedID = nil
        }
        configure()
    }

    // MARK: - Searching

    private func configure() {
        let wanted = isForeground ? observed?.identity : nil
        guard wanted != identity else { return }
        identity = wanted
        stop()
        guard let wanted else { return }
        search = Task { [weak self] in
            guard let key = await self?.key(for: wanted), !Task.isCancelled else { return }
            await self?.browse(key: key)
        }
        expiry = Task { [weak self] in
            try? await Task.sleep(for: Self.selectionGrace)
            guard let self, !Task.isCancelled, self.active == nil else { return }
            selectedID = nil
        }
    }

    private func key(for identity: RemoteIdentity) async -> RemoteKey? {
        if let derived, derived.identity == identity { return derived.key }
        guard let key = await RemoteKey.derive(account: identity.account, secret: identity.secret) else { return nil }
        derived = (identity, key)
        return key
    }

    private func browse(key: RemoteKey) async {
        self.key = key
        while !Task.isCancelled {
            let browser = RemoteBrowser()
            self.browser = browser
            browser.start()
            for await found in browser.hosts {
                reconcile(found.filter { $0.matches(key) })
            }
            guard !Task.isCancelled else { return }
            reconcile([])
            try? await Task.sleep(for: Self.retryDelay)
        }
    }

    private func stop() {
        search?.cancel()
        search = nil
        expiry?.cancel()
        expiry = nil
        browser?.cancel()
        browser = nil
        key = nil
        hosts = []
        attempts = [:]
        let open = Array(links.values)
        links = [:]
        for device in open {
            device.close()
        }
        devices = []
    }

    private func reconcile(_ found: [RemoteBrowser.Host]) {
        hosts = found
        let ids = Set(found.map(\.id))
        for (id, device) in links where !ids.contains(id) {
            links[id] = nil
            attempts[id] = nil
            if selectedID == id { selectedID = nil }
            device.close()
        }
        publish()
        for host in found where links[host.id] == nil {
            connect(host)
        }
    }

    private func connect(_ host: RemoteBrowser.Host) {
        guard let key, links[host.id] == nil else { return }
        let device = RemoteDevice(host: host, key: key)
        links[host.id] = device
        device.start(
            onChange: { [weak self] device, wasPlaying in self?.changed(device, wasPlaying: wasPlaying) },
            onClose: { [weak self] device in self?.closed(device) }
        )
    }

    private func changed(_ device: RemoteDevice, wasPlaying: Bool) {
        guard links[device.id] === device else { return }
        attempts[device.id] = nil
        publish()
        guard selectedID == nil, device.player.isPlaying, !wasPlaying, !declined.contains(device.id),
              observed?.isLocalPlaying != true else { return }
        selectedID = device.id
    }

    private func closed(_ device: RemoteDevice) {
        guard links[device.id] === device else { return }
        links[device.id] = nil
        publish()
        guard let host = hosts.first(where: { $0.id == device.id }) else { return }
        let attempt = (attempts[host.id] ?? 0) + 1
        attempts[host.id] = attempt
        guard attempt <= Self.attemptLimit else {
            if selectedID == host.id { selectedID = nil }
            return
        }
        Task { [weak self] in
            try? await Task.sleep(for: Self.retryDelay * attempt)
            guard let self, self.hosts.contains(host) else { return }
            connect(host)
        }
    }

    private func publish() {
        let ready = links.values.filter(\.isReady)
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
        if ready.map(\.id) != devices.map(\.id) { devices = ready }
    }

    private static let retryDelay: Duration = .seconds(2)
    private static let attemptLimit = 4
    private static let selectionGrace: Duration = .seconds(10)
}
#endif
