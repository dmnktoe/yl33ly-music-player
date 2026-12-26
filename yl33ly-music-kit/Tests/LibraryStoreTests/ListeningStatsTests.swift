import Foundation
import NavidromeKit
import Testing
@testable import LibraryStore

@Suite("Listening statistics")
struct ListeningStatsTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        calendar.firstWeekday = 2
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
    }

    private var now: Date { date(2026, 3, 18) }

    private var tracks: [TrackRow] {
        [
            TrackRow(
                id: "t1", title: "One", artist: "Alpha", album: "First", albumID: "al1",
                albumArtist: "Alpha", albumArtistID: "a1", genre: "Electronic", duration: 200
            ),
            TrackRow(
                id: "t2", title: "Two", artist: "Alpha", album: "First", albumID: "al1",
                albumArtist: "Alpha", albumArtistID: "a1", genre: "Electronic", duration: 100
            ),
            TrackRow(
                id: "t3", title: "Three", artist: "Beta", album: "Second", albumID: "al2",
                albumArtist: "Beta", albumArtistID: "a2", genre: "Pop", duration: 600
            ),
        ]
    }

    private var week: [PlayRecord] {
        [
            PlayRecord(id: 1, trackID: "t1", playedAt: date(2026, 3, 18, 10)),
            PlayRecord(id: 2, trackID: "t1", playedAt: date(2026, 3, 17, 20)),
            PlayRecord(id: 3, trackID: "t2", playedAt: date(2026, 3, 16, 20)),
            PlayRecord(id: 4, trackID: "t3", playedAt: date(2026, 3, 12, 0)),
            PlayRecord(id: 5, trackID: "t3", playedAt: date(2026, 3, 11, 23)),
            PlayRecord(id: 6, trackID: "t2", playedAt: date(2026, 3, 4, 12)),
            PlayRecord(id: 7, trackID: "gone", playedAt: date(2026, 3, 18, 9)),
            PlayRecord(id: 8, trackID: "t1", playedAt: date(2026, 3, 19, 9)),
        ]
    }

    private func summary(_ period: ListeningPeriod, records: [PlayRecord]? = nil) -> ListeningStats {
        ListeningStats.make(from: records ?? week, tracks: tracks, period: period, now: now, calendar: calendar)
    }

    @Test("The last seven days count today and the six days before, and compare with the week before")
    func weekTotals() {
        let stats = summary(.week)

        #expect(stats.plays == 5)
        #expect(stats.seconds == 1100)
        #expect(stats.previousSeconds == 600)
        #expect(stats.trackCount == 3)
        #expect(stats.artistCount == 2)
        #expect(stats.activeDays == 4)
        #expect(stats.longestStreak == 3)
        #expect(!stats.isEmpty)
    }

    @Test("Hours add up when a cell covers more than one")
    func groupedHours() {
        let stats = summary(.week)

        #expect(stats.hours(per: 1) == stats.hours)
        #expect(stats.hours(per: 2).allSatisfy { $0.count == 12 })
        #expect(stats.hours(per: 2).map { $0.reduce(0, +) } == stats.hours.map { $0.reduce(0, +) })
        #expect(stats.hours(per: 2)[0][10] == stats.hours[0][20] + stats.hours[0][21])
    }

    @Test("Songs and albums rank by plays, artists and genres by listening time")
    func leaders() {
        let stats = summary(.week)

        #expect(stats.tracks.map(\.id) == ["t1", "t3", "t2"])
        #expect(stats.tracks.first?.plays == 2)
        #expect(stats.tracks.first?.detail == "Alpha")
        #expect(stats.tracks.map { $0.artists.map(\.key) } == [tracks[0], tracks[2], tracks[1]].map { [$0.albumArtistKey] })
        #expect(stats.albums.allSatisfy { $0.artists.map(\.name) == [$0.detail] })
        #expect(stats.albums.map(\.id) == ["al1", "al2"])
        #expect(stats.albums.first?.plays == 3)
        #expect(stats.artists.map(\.id) == ["a2", "a1"])
        #expect(stats.artists.map(\.seconds) == [600, 500])
        #expect(stats.genres.map(\.name) == ["Pop", "Electronic"])
    }

    @Test("The limit caps every ranking")
    func limit() {
        let stats = ListeningStats.make(from: week, tracks: tracks, period: .week, now: now, calendar: calendar, limit: 1)

        #expect(stats.tracks.map(\.id) == ["t1"])
        #expect(stats.artists.map(\.id) == ["a2"])
        #expect(stats.trackCount == 3)
    }

    @Test("A week has one bar for every day, also for days without music")
    func dailyTimeline() {
        let stats = summary(.week)

        #expect(stats.granularity == .day)
        #expect(stats.timeline.map(\.start) == (12...18).map { date(2026, 3, $0, 0) })
        #expect(stats.timeline.map(\.plays) == [1, 0, 0, 0, 1, 1, 2])
        #expect(stats.timeline.last?.seconds == 200)
    }

    @Test("Plays land on their weekday and hour, counted from the calendar's first weekday")
    func hours() {
        let stats = summary(.week)

        #expect(stats.hours[0][20] == 1)
        #expect(stats.hours[1][20] == 1)
        #expect(stats.hours[2][9] == 1)
        #expect(stats.hours[2][10] == 1)
        #expect(stats.hours[3][0] == 1)
        #expect(stats.hours.joined().reduce(0, +) == 5)
        #expect(stats.busiestHour == 1)
    }

    @Test("A year runs over twelve calendar months")
    func year() {
        let records = [
            PlayRecord(id: 1, trackID: "t1", playedAt: date(2025, 4, 1, 0)),
            PlayRecord(id: 2, trackID: "t3", playedAt: date(2025, 3, 31, 23)),
            PlayRecord(id: 3, trackID: "t2", playedAt: date(2026, 3, 1)),
        ]
        let stats = summary(.year, records: records)

        #expect(stats.plays == 2)
        #expect(stats.previousSeconds == 600)
        #expect(stats.granularity == .month)
        #expect(stats.timeline.count == 12)
        #expect(stats.timeline.first?.start == date(2025, 4, 1, 0))
        #expect(stats.timeline.first?.plays == 1)
        #expect(stats.timeline.last?.start == date(2026, 3, 1, 0))
        #expect(stats.timeline.last?.plays == 1)
    }

    @Test("All time starts with the month of the first play and has nothing to compare with")
    func allTime() {
        let records = [
            PlayRecord(id: 1, trackID: "t1", playedAt: date(2025, 12, 6)),
            PlayRecord(id: 2, trackID: "t1", playedAt: date(2026, 3, 2)),
        ]
        let stats = summary(.all, records: records)

        #expect(stats.plays == 2)
        #expect(stats.previousSeconds == nil)
        #expect(stats.timeline.map(\.start) == [date(2025, 12, 1, 0), date(2026, 1, 1, 0), date(2026, 2, 1, 0), date(2026, 3, 1, 0)])
        #expect(stats.timeline.map(\.plays) == [1, 0, 0, 1])
    }

    @Test("Without plays there is nothing to show")
    func empty() {
        let stats = summary(.month, records: [])

        #expect(stats.isEmpty)
        #expect(stats.timeline.isEmpty)
        #expect(stats.tracks.isEmpty)
        #expect(stats.longestStreak == 0)
        #expect(stats.previousSeconds == 0)
    }

    @Test("A streak is the longest run of days in a row")
    func streak() {
        let records = [15, 16, 17, 10, 11, 12, 13, 18].enumerated().map { index, day in
            PlayRecord(id: Int64(index), trackID: "t1", playedAt: date(2026, 3, day))
        }
        #expect(summary(.month, records: records).longestStreak == 4)
        #expect(summary(.month, records: records).activeDays == 8)
    }

    @Test("A streak runs on where daylight-saving time starts at midnight")
    func streakAcrossMidnightChange() throws {
        var cairo = Calendar(identifier: .gregorian)
        cairo.timeZone = try #require(TimeZone(identifier: "Africa/Cairo"))
        let noons = try (24...28).map { day in
            try #require(cairo.date(from: DateComponents(year: 2026, month: 4, day: day, hour: 12)))
        }
        let records = noons.enumerated().map { PlayRecord(id: Int64($0.offset), trackID: "t1", playedAt: $0.element) }
        let last = try #require(noons.last)
        let stats = ListeningStats.make(from: records, tracks: tracks, period: .month, now: last, calendar: cairo)
        #expect(stats.longestStreak == 5)
    }
}
