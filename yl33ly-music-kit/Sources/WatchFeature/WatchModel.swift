#if os(watchOS)
import Foundation
import NowPlayingShare
import Observation
import UIKit
import WatchLink
import WidgetKit

@Observable
public final class WatchModel {
    struct Artwork {
        let id: String
        let image: UIImage
        let tint: WidgetTint?
    }

    private(set) var snapshot: WatchSnapshot?
    private(set) var isReachable = false
    private(set) var artwork: Artwork?
    private var prediction: WatchPlayer?

    @ObservationIgnored let covers: WatchCovers
    @ObservationIgnored private let link: WatchSessionLink
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private var isStarted = false
    @ObservationIgnored private var pending = 0
    @ObservationIgnored private var artworkID: String?
    @ObservationIgnored private var artworkTask: Task<Void, Never>?
    @ObservationIgnored private var sharedCover: String?
    @ObservationIgnored private var shared: NowPlayingSnapshot?
    @ObservationIgnored private var hasShared = false

    public init() {
        let link = WatchSessionLink()
        self.link = link
        covers = WatchCovers(link: link)
        defaults = .standard
    }

    var player: WatchPlayer { prediction ?? snapshot?.player ?? .idle }
    var library: WatchLibrary { snapshot?.library ?? .empty }
    var account: WatchAccount? { snapshot?.account }

    // MARK: - Start

    public func start() {
        guard !isStarted else { return }
        isStarted = true
        if let data = defaults.data(forKey: Self.snapshotKey), let stored = WatchWire.decode(WatchSnapshot.self, from: data) {
            snapshot = stored
            updateArtwork()
        }
        PlaybackRemote.handler = { [weak self] command in
            await self?.run(command)
        }
        link.activate(
            onSnapshot: { [weak self] in self?.accept($0) },
            onReachability: { [weak self] in self?.setReachable($0) }
        )
    }

    private func setReachable(_ isReachable: Bool) {
        guard isReachable != self.isReachable else { return }
        self.isReachable = isReachable
        guard isReachable else { return }
        if artwork == nil {
            artworkID = nil
            updateArtwork()
        }
        Task { await refresh() }
    }

    // MARK: - Requests

    func refresh() async {
        await perform(.refresh)
    }

    @discardableResult
    func perform(_ request: WatchRequest) async -> Bool {
        if request.changesPlayback {
            prediction = player.predicting(request, at: Date())
        }
        pending += 1
        let reply = await link.send(request)
        pending -= 1
        if pending == 0 { prediction = nil }
        guard case .snapshot(let new) = reply else {
            if request.changesPlayback { WatchHaptics.failure() }
            return false
        }
        accept(new)
        return true
    }

    func receivePending() async {
        await link.drain()
    }

    func tracks(of collection: WatchCollection) async -> WatchTrackList? {
        guard case .tracks(let list) = await link.send(.tracks(collection)) else { return nil }
        return list
    }

    func queue() async -> WatchQueue? {
        guard case .queue(let queue) = await link.send(.queue) else { return nil }
        return queue
    }

    private func run(_ command: PlaybackRemoteCommand) async {
        switch command {
        case .togglePlayPause: await perform(.togglePlayPause)
        case .next: await perform(.next)
        case .playAlbum(let id): await perform(.play(.album(id), startAt: nil, shuffled: false))
        case .playSong: break
        }
    }

    // MARK: - State

    private func accept(_ new: WatchSnapshot) {
        guard new.replaces(snapshot) else { return }
        snapshot = new
        if pending == 0 { prediction = nil }
        if let data = WatchWire.encode(new) {
            defaults.set(data, forKey: Self.snapshotKey)
        }
        updateArtwork()
        share()
    }

    private func updateArtwork() {
        let id = snapshot?.player.item?.cover
        guard id != artworkID else { return }
        artworkID = id
        artworkTask?.cancel()
        guard let id else {
            artwork = nil
            sharedCover = nil
            return
        }
        if let cover = covers.cached(id: id, pixels: WatchWire.artworkPixels) {
            show(cover, id: id)
            return
        }
        artworkTask = Task {
            let cover = await covers.cover(id: id, pixels: WatchWire.artworkPixels)
            guard !Task.isCancelled, artworkID == id else { return }
            guard let cover else {
                artwork = nil
                return
            }
            show(cover, id: id)
            share()
        }
    }

    private func show(_ cover: WatchCovers.Cover, id: String) {
        artwork = Artwork(id: id, image: cover.image, tint: cover.tint)
        let key = NowPlayingShare.coverKey(id: id, size: .thumbnail)
        if !NowPlayingShare.hasCover(key) {
            NowPlayingShare.writeCover(cover.jpeg, key: key)
        }
        NowPlayingShare.pruneCovers(keeping: [key])
        sharedCover = key
    }

    private func share() {
        let player = snapshot?.player
        let new = player?.item.map {
            NowPlayingSnapshot(
                trackID: $0.id, albumID: $0.albumID, title: $0.title, artist: $0.subtitle, isPlaying: player?.isPlaying ?? false,
                cover: artwork?.id == $0.cover ? sharedCover : nil, tint: artwork?.id == $0.cover ? artwork?.tint : nil,
                isLive: $0.isLive
            )
        }
        guard !hasShared || new != shared else { return }
        hasShared = true
        shared = new
        NowPlayingShare.write(new)
        WidgetCenter.shared.reloadAllTimelines()
    }

    private static let snapshotKey = "watchSnapshot"
}
#endif
