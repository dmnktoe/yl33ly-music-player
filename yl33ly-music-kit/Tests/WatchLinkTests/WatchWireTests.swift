import Foundation
import NowPlayingShare
import Testing
import WatchLink

@Suite("Watch wire format")
struct WatchWireTests {
    static let track = WatchTrack(id: "t1", title: "Song", artist: "Artist", duration: 215, cover: "c1", isStarred: true)

    static let snapshot = WatchSnapshot(
        stamp: WatchStamp(epoch: 100, serial: 7),
        account: WatchAccount(name: "home"),
        player: WatchPlayer(
            item: WatchNowPlaying(id: "t1", title: "Song", subtitle: "Artist", albumID: "a1", duration: 215, cover: "c1"),
            status: .playing,
            position: WatchPosition(seconds: 12, date: Date(timeIntervalSinceReferenceDate: 1_000), rate: 1),
            isShuffled: true, repeatMode: .all, canGoBack: true, canSkip: true, upcomingCount: 4
        ),
        library: WatchLibrary(
            recentAlbums: [WatchItem(id: "a1", title: "Album", subtitle: "Artist", cover: "c1")],
            mixes: [WatchItem(id: "m1", title: "Mix", count: 25)],
            playlists: [WatchItem(id: "p1", title: "Playlist", count: 12)],
            stations: [WatchItem(id: "s1", title: "Station", cover: WatchNowPlaying.stationItemID("s1"))],
            smartLists: [WatchSmartListSummary(list: .favorites, count: 3)]
        )
    )

    @Test("A snapshot survives the trip through the application context")
    func contextRoundTrip() throws {
        let context = try #require(WatchWire.context(for: Self.snapshot))
        #expect(WatchWire.snapshot(in: context) == Self.snapshot)
    }

    @Test("A context without a snapshot, or with one that can't be read, yields nothing")
    func rejectsForeignContext() {
        #expect(WatchWire.snapshot(in: [:]) == nil)
        #expect(WatchWire.snapshot(in: [WatchWire.snapshotKey: "text"]) == nil)
        #expect(WatchWire.snapshot(in: [WatchWire.snapshotKey: Data([1, 2, 3])]) == nil)
    }

    @Test("Every request survives encoding", arguments: [
        WatchRequest.refresh, .togglePlayPause, .next, .previous,
        .setFavorite(trackID: "t1", isStarred: true), .setShuffled(true), .setRepeatMode(.one),
        .play(.album("a1"), startAt: nil, shuffled: false), .play(.playlist("p1"), startAt: 3, shuffled: false),
        .play(.smartList(.mostPlayed), startAt: nil, shuffled: true), .playStation("s1"), .jump(entryID: 42),
        .tracks(.smartList(.favorites)), .queue, .cover(id: "c1", pixels: WatchWire.artworkPixels),
    ])
    func requestRoundTrip(request: WatchRequest) throws {
        let data = try #require(WatchWire.encode(request))
        #expect(WatchWire.decode(WatchRequest.self, from: data) == request)
    }

    @Test("Every reply survives encoding", arguments: [
        WatchReply.snapshot(snapshot),
        .tracks(WatchTrackList(collection: .album("a1"), title: "Album", subtitle: "Artist", cover: "c1", tracks: [track], total: 1)),
        .queue(WatchQueue(current: WatchQueueEntry(id: 1, track: track), upcoming: [WatchQueueEntry(id: 2, track: track)], total: 9)),
        .cover(WatchCoverImage(jpeg: Data([0xFF, 0xD8, 0xFF]), tint: WidgetTint(red: 0.2, green: 0.4, blue: 0.6))),
        .failed(.notSignedIn),
    ])
    func replyRoundTrip(reply: WatchReply) throws {
        let data = try #require(WatchWire.encode(reply))
        #expect(WatchWire.decode(WatchReply.self, from: data) == reply)
    }

    @Test("Only requests that change playback are predicted on the watch")
    func changesPlayback() {
        #expect(WatchRequest.togglePlayPause.changesPlayback)
        #expect(WatchRequest.play(.album("a1"), startAt: nil, shuffled: false).changesPlayback)
        #expect(!WatchRequest.refresh.changesPlayback)
        #expect(!WatchRequest.queue.changesPlayback)
        #expect(!WatchRequest.tracks(.album("a1")).changesPlayback)
        #expect(!WatchRequest.cover(id: "c1", pixels: WatchWire.thumbnailPixels).changesPlayback)
    }

    @Test("A snapshot replaces only an older one")
    func stampOrdering() {
        let shown = WatchSnapshot(stamp: WatchStamp(epoch: 100, serial: 7), account: nil)
        #expect(shown.replaces(nil))
        #expect(!shown.replaces(shown))
        #expect(WatchSnapshot(stamp: WatchStamp(epoch: 100, serial: 8), account: nil).replaces(shown))
        #expect(!WatchSnapshot(stamp: WatchStamp(epoch: 100, serial: 6), account: nil).replaces(shown))
        #expect(WatchSnapshot(stamp: WatchStamp(epoch: 101, serial: 1), account: nil).replaces(shown))
        #expect(!WatchSnapshot(stamp: WatchStamp(epoch: 99, serial: 50), account: nil).replaces(shown))
    }

    @Test("Lists report how many entries were left out")
    func hiddenCounts() {
        let list = WatchTrackList(collection: .smartList(.mostPlayed), title: "Most Played", subtitle: "", tracks: [Self.track], total: 140)
        #expect(list.hiddenCount == 139)
        #expect(WatchQueue(upcoming: [WatchQueueEntry(id: 2, track: Self.track)], total: 1).hiddenCount == 0)
        #expect(WatchQueue(upcoming: [], total: 0).hiddenCount == 0)
    }

    @Test("A library with nothing to show is empty")
    func emptyLibrary() {
        #expect(WatchLibrary.empty.isEmpty)
        #expect(WatchLibrary(smartLists: [WatchSmartListSummary(list: .favorites, count: 0)]).isEmpty)
        #expect(!WatchLibrary(smartLists: [WatchSmartListSummary(list: .favorites, count: 2)]).isEmpty)
        #expect(!WatchLibrary(stations: [WatchItem(id: "s1", title: "Station")]).isEmpty)
    }
}
