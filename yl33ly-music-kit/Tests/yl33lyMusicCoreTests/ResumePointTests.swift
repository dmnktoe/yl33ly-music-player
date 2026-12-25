import Foundation
import LibraryStore
import Testing
@testable import yl33lyMusicCore

@Suite("Continue Listening")
struct ResumePointTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)
    private let albumTrackIDs = ["a1", "a2", "a3"]

    private func track(_ id: String, album: String?, duration: Int = 200, lastPlayed: Date? = nil) -> TrackRow {
        TrackRow(
            id: id, title: id, artist: "Artist", album: album ?? "", albumID: album, albumArtist: "Artist", albumArtistID: nil,
            duration: duration, lastPlayed: lastPlayed
        )
    }

    private func album(_ id: String) -> AlbumRow {
        AlbumRow(id: id, name: id, artist: "Artist", artistID: nil, songCount: 3, duration: 600, year: 2020, genres: [])
    }

    private func point(_ album: String = "a", track: String? = "a2", position: TimeInterval = 80, date: Date? = nil) -> ResumePoint {
        ResumePoint(albumID: album, trackID: track, position: position, date: date ?? now)
    }

    @Test("Another album takes over after half a minute, not at once")
    func threshold() {
        let other = track("b1", album: "b")
        let early = ResumePoint.updated(point(), track: other, position: 29, listened: 29, at: now)
        #expect(early == point())
        let later = ResumePoint.updated(point(), track: other, position: 30, listened: 30, at: now)
        #expect(later == point("b", track: "b1", position: 30))
        #expect(ResumePoint.updated(nil, track: other, position: 5, listened: 5, at: now) == nil)
    }

    @Test("Half of a short song is enough")
    func shortSong() {
        #expect(ResumePoint.threshold(duration: 40) == 20)
        #expect(ResumePoint.threshold(duration: 600) == 30)
        #expect(ResumePoint.threshold(duration: 0) == 30)
    }

    @Test("Within the same album the point follows at once")
    func sameAlbum() {
        let updated = ResumePoint.updated(point(), track: track("a3", album: "a"), position: 1, listened: 1, at: now)
        #expect(updated == point(track: "a3", position: 1))
    }

    @Test("A song without an album leaves the point alone")
    func withoutAlbum() {
        #expect(ResumePoint.updated(point(), track: track("x", album: nil), position: 90, listened: 90, at: now) == point())
    }

    @Test("Seeking moves the position only in the song it belongs to")
    func seeking() {
        #expect(point().moved(to: 120, in: track("a2", album: "a")) == point(position: 120))
        #expect(point().moved(to: 120, in: track("b1", album: "b")) == point())
    }

    @Test("A finished song leads to the next one, a finished album to its start")
    func finishing() {
        let next = point().finished(track("a2", album: "a"), albumTrackIDs: albumTrackIDs, at: now)
        #expect(next == point(track: "a3", position: 0))
        let end = point(track: "a3").finished(track("a3", album: "a"), albumTrackIDs: albumTrackIDs, at: now)
        #expect(end == point(track: nil, position: 0))
        #expect(end.start(in: albumTrackIDs) == (0, 0))
    }

    @Test("Playback starts at the saved song and position")
    func starting() {
        #expect(point().start(in: albumTrackIDs) == (1, 80))
        #expect(point(track: "gone").start(in: albumTrackIDs) == (0, 0))
    }

    @MainActor
    @Test("The point survives a restart and belongs to one server")
    func storage() throws {
        let name = "ResumePointTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        point().save(serverID: "one", to: defaults)
        #expect(ResumePoint.load(serverID: "one", from: defaults) == point())
        #expect(ResumePoint.load(serverID: "two", from: defaults) == nil)
        ResumePoint.remove(serverID: "one", from: defaults)
        #expect(ResumePoint.load(serverID: "one", from: defaults) == nil)
    }

    @Test("The album to continue comes first and only once")
    func shelfOrder() async {
        let tracks = [
            track("b1", album: "b", lastPlayed: now.addingTimeInterval(-60)), track("a1", album: "a", lastPlayed: now.addingTimeInterval(-90)),
        ]
        let albums = [album("a"), album("b"), album("c")]
        let resumed = await HomeShelves.recentlyPlayed(tracks: tracks, albums: albums, since: nil, resuming: point())
        #expect(resumed.map(\.id) == ["a", "b"])
        let unplayed = await HomeShelves.recentlyPlayed(tracks: tracks, albums: albums, since: nil, resuming: point("c"))
        #expect(unplayed.map(\.id) == ["c", "b", "a"])
    }

    @Test("A shorter list keeps the album to continue and stops at its limit")
    func shortList() {
        let tracks = [
            track("b1", album: "b", lastPlayed: now.addingTimeInterval(-60)), track("a1", album: "a", lastPlayed: now.addingTimeInterval(-90)),
        ]
        let albums = [album("a"), album("b"), album("c")]
        let two = HomeShelves.latestAlbums(tracks: tracks, albums: albums, since: nil, resuming: point("c"), limit: 2)
        #expect(two.map(\.id) == ["c", "b"])
        let one = HomeShelves.latestAlbums(tracks: tracks, albums: albums, since: nil, resuming: point("c"), limit: 1)
        #expect(one.map(\.id) == ["c"])
        #expect(HomeShelves.latestAlbums(tracks: tracks, albums: albums, since: nil, limit: 0).isEmpty)
    }

    @Test("A later play on another device and a cleared history win")
    func shelfWithoutPoint() async {
        let tracks = [track("b1", album: "b", lastPlayed: now.addingTimeInterval(60))]
        let albums = [album("a"), album("b")]
        let elsewhere = await HomeShelves.recentlyPlayed(tracks: tracks, albums: albums, since: nil, resuming: point())
        #expect(elsewhere.map(\.id) == ["b"])
        let cleared = await HomeShelves.recentlyPlayed(
            tracks: tracks, albums: albums, since: now.addingTimeInterval(120), resuming: point()
        )
        #expect(cleared.isEmpty)
    }
}
