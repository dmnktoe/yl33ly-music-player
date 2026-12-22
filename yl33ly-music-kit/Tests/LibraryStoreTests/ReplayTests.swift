import Foundation
import Testing
@testable import LibraryStore

@Suite("Music Replay")
struct ReplayTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) throws -> Date {
        try #require(calendar.date(from: DateComponents(year: year, month: month, day: day)))
    }

    private let tracks = [
        TrackRow(
            id: "t1", title: "One", artist: "Anna", album: "First", albumID: "al1", albumArtist: "Anna", albumArtistID: "a1",
            genre: "Pop", duration: 100, playCount: 5
        ),
        TrackRow(
            id: "t2", title: "Two", artist: "Anna", album: "First", albumID: "al1", albumArtist: "Anna", albumArtistID: "a1",
            genre: "Rock", duration: 200, playCount: 2
        ),
        TrackRow(
            id: "t3", title: "Three", artist: "Ben", album: "Second", albumID: "al2", albumArtist: "Ben", albumArtistID: "a2",
            genre: "Rock", duration: 60, playCount: 4
        ),
        TrackRow(id: "t4", title: "Never", artist: "Cleo", album: "", albumID: nil, albumArtist: "Cleo", albumArtistID: "a3"),
    ]

    @Test("All-time figures match the play counts of the library")
    func allTime() async {
        let replay = await Replay.allTime(tracks: tracks, covers: ArtistCovers())
        #expect(replay.plays == 11)
        #expect(replay.seconds == 5 * 100 + 2 * 200 + 4 * 60)
        #expect(replay.songs.map(\.id) == ["t1", "t3", "t2"])
        #expect(replay.albums.map(\.plays) == [7, 4])
        #expect(replay.artists.map(\.title) == ["Anna", "Ben"])
        #expect(replay.genres.map(\.title) == ["Rock", "Pop"])
    }

    @Test("A period counts only its own plays and skips deleted tracks")
    func period() async throws {
        let inside = Int(try date(2026, 5, 10).timeIntervalSince1970)
        let outside = Int(try date(2025, 5, 10).timeIntervalSince1970)
        let plays = [
            PlayHistory.Play(trackID: "t2", playedAt: inside), PlayHistory.Play(trackID: "t2", playedAt: inside + 300),
            PlayHistory.Play(trackID: "t1", playedAt: outside), PlayHistory.Play(trackID: "gone", playedAt: inside),
        ]
        let interval = try #require(ReplayPeriod.year(2026).interval(in: calendar))
        let replay = await Replay.during(interval, plays: plays, tracks: tracks, covers: ArtistCovers())
        #expect(replay.plays == 2)
        #expect(replay.songs.map(\.id) == ["t2"])
    }

    @Test("Only periods with recorded plays are offered")
    func periods() throws {
        let now = try date(2026, 1, 15)
        #expect(
            ReplayPeriod.available(since: try date(2024, 6, 1), now: now, calendar: calendar)
                == [.allTime, .month(year: 2026, month: 1), .month(year: 2025, month: 12), .year(2026), .year(2025), .year(2024)]
        )
        #expect(
            ReplayPeriod.available(since: try date(2026, 1, 3), now: now, calendar: calendar)
                == [.allTime, .month(year: 2026, month: 1), .year(2026)]
        )
    }

    @Test("Plays survive a relaunch, and server plays replace their local copy")
    func history() async throws {
        let directory = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: directory) }
        let began = Date(timeIntervalSince1970: 1_000_000)
        let first = PlayHistory(directory: directory, now: began)
        await first.record(trackID: "t1", at: Date(timeIntervalSince1970: 1_000_100.7))
        await first.record(trackID: "t2", at: Date(timeIntervalSince1970: 1_000_200))

        let second = PlayHistory(directory: directory)
        #expect(await second.snapshot.start == began)
        #expect(await second.snapshot.plays.count == 2)

        await second.merge([.init(trackID: "t9", playedAt: 500), .init(trackID: "t1", playedAt: 1_000_101)])
        let merged = await PlayHistory(directory: directory).snapshot
        #expect(merged.start == Date(timeIntervalSince1970: 500))
        #expect(merged.plays.map(\.trackID) == ["t9", "t1", "t2"])
    }
}
