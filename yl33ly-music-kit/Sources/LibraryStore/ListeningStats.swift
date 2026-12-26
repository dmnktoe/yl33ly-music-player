import Foundation
import NavidromeKit

public enum ListeningPeriod: String, CaseIterable, Identifiable, Sendable {
    case week
    case month
    case year
    case all

    public var id: Self { self }

    public func interval(endingAt now: Date, calendar: Calendar) -> DateInterval? {
        let today = calendar.startOfDay(for: now)
        let start: Date?
        switch self {
        case .week:
            start = calendar.date(byAdding: .day, value: -6, to: today)
        case .month:
            start = calendar.date(byAdding: .day, value: -29, to: today)
        case .year:
            let month = calendar.dateInterval(of: .month, for: now)?.start ?? today
            start = calendar.date(byAdding: .month, value: -11, to: month)
        case .all:
            start = nil
        }
        guard let start, start <= now else { return nil }
        return DateInterval(start: start, end: now)
    }

    func previousInterval(before interval: DateInterval, calendar: Calendar) -> DateInterval? {
        let start: Date?
        switch self {
        case .week: start = calendar.date(byAdding: .day, value: -7, to: interval.start)
        case .month: start = calendar.date(byAdding: .day, value: -30, to: interval.start)
        case .year: start = calendar.date(byAdding: .month, value: -12, to: interval.start)
        case .all: start = nil
        }
        guard let start, start < interval.start else { return nil }
        return DateInterval(start: start, end: interval.start)
    }
}

public struct ListeningStats: Sendable, Equatable {
    public struct Leader: Sendable, Equatable, Identifiable {
        public var id: String
        public var name: String
        public var detail: String
        public var artists: [ArtistCredit]
        public var coverArt: String?
        public var plays: Int
        public var seconds: Int

        public init(
            id: String, name: String, detail: String = "", artists: [ArtistCredit] = [], coverArt: String? = nil,
            plays: Int = 0, seconds: Int = 0
        ) {
            self.id = id
            self.name = name
            self.detail = detail
            self.artists = artists
            self.coverArt = coverArt
            self.plays = plays
            self.seconds = seconds
        }
    }

    public struct Bucket: Sendable, Equatable, Identifiable {
        public var start: Date
        public var plays: Int
        public var seconds: Int

        public var id: Date { start }

        public init(start: Date, plays: Int = 0, seconds: Int = 0) {
            self.start = start
            self.plays = plays
            self.seconds = seconds
        }
    }

    public enum Granularity: Sendable, Equatable {
        case day
        case month
    }

    public static let hoursPerDay = 24
    public static let daysPerWeek = 7

    public var plays = 0
    public var seconds = 0
    public var previousSeconds: Int?
    public var trackCount = 0
    public var artistCount = 0
    public var activeDays = 0
    public var longestStreak = 0
    public var tracks: [Leader] = []
    public var artists: [Leader] = []
    public var albums: [Leader] = []
    public var genres: [Leader] = []
    public var timeline: [Bucket] = []
    public var granularity = Granularity.day
    public var hours = Array(repeating: Array(repeating: 0, count: ListeningStats.hoursPerDay), count: ListeningStats.daysPerWeek)

    public var isEmpty: Bool { plays == 0 }
    public var busiestHour: Int { hours.reduce(0) { max($0, $1.max() ?? 0) } }

    public init() {}

    public func hours(per cell: Int) -> [[Int]] {
        hours.map { day in
            stride(from: 0, to: day.count, by: max(cell, 1)).map { start in
                day[start..<min(start + max(cell, 1), day.count)].reduce(0, +)
            }
        }
    }

    public static func make(
        from records: [PlayRecord], tracks: [TrackRow], period: ListeningPeriod,
        now: Date = Date(), calendar: Calendar = .current, limit: Int = 5
    ) -> ListeningStats {
        var stats = ListeningStats()
        let byID = Dictionary(tracks.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let interval = period.interval(endingAt: now, calendar: calendar)
        let chosen = records.filter { record in
            guard record.playedAt <= now else { return false }
            guard let interval else { return true }
            return record.playedAt >= interval.start
        }
        if let interval, let previous = period.previousInterval(before: interval, calendar: calendar) {
            stats.previousSeconds = records.reduce(0) { sum, record in
                record.playedAt >= previous.start && record.playedAt < previous.end
                    ? sum + (byID[record.trackID]?.duration ?? 0)
                    : sum
            }
        }

        stats.granularity = period == .week || period == .month ? .day : .month
        let unit: Calendar.Component = stats.granularity == .day ? .day : .month
        var buckets: [Date: Bucket] = [:]
        var days = Set<Date>()
        var songs: [String: Leader] = [:]
        var artists: [String: Leader] = [:]
        var albums: [String: Leader] = [:]
        var genres: [String: Leader] = [:]

        for record in chosen {
            let track = byID[record.trackID]
            let seconds = track?.duration ?? 0
            stats.plays += 1
            stats.seconds += seconds

            let parts = calendar.dateComponents([.weekday, .hour], from: record.playedAt)
            if let weekday = parts.weekday, let hour = parts.hour, hour >= 0, hour < hoursPerDay {
                stats.hours[(weekday - calendar.firstWeekday + daysPerWeek) % daysPerWeek][hour] += 1
            }
            days.insert(calendar.startOfDay(for: record.playedAt))
            let slot = calendar.dateInterval(of: unit, for: record.playedAt)?.start ?? calendar.startOfDay(for: record.playedAt)
            buckets[slot, default: Bucket(start: slot)].plays += 1
            buckets[slot, default: Bucket(start: slot)].seconds += seconds

            guard let track else { continue }
            count(&songs, key: track.id, seconds: seconds) {
                Leader(
                    id: track.id, name: track.title, detail: track.artist, artists: track.linkedArtists, coverArt: track.coverArt
                )
            }
            if !track.isCompilation {
                count(&artists, key: track.albumArtistKey, seconds: seconds) {
                    Leader(id: track.albumArtistKey, name: track.albumArtist)
                }
            }
            if let albumID = track.albumID {
                count(&albums, key: albumID, seconds: seconds) {
                    Leader(
                        id: albumID, name: track.album, detail: track.albumArtist,
                        artists: [ArtistCredit(key: track.albumArtistKey, name: track.albumArtist, sortName: track.albumArtistSort)],
                        coverArt: track.coverArt
                    )
                }
            }
            if !track.genre.isEmpty {
                count(&genres, key: track.genre, seconds: seconds) {
                    Leader(id: track.genre, name: track.genre)
                }
            }
        }

        stats.trackCount = songs.count
        stats.artistCount = artists.count
        stats.activeDays = days.count
        stats.longestStreak = streak(in: days, calendar: calendar)
        stats.tracks = ranked(songs.values, limit: limit) { ($0.plays, $0.seconds) }
        stats.albums = ranked(albums.values, limit: limit) { ($0.plays, $0.seconds) }
        stats.artists = ranked(artists.values, limit: limit) { ($0.seconds, $0.plays) }
        stats.genres = ranked(genres.values, limit: limit) { ($0.seconds, $0.plays) }

        let first = interval?.start ?? chosen.map(\.playedAt).min()
        if let first, !chosen.isEmpty {
            stats.timeline = filled(buckets, from: first, to: now, unit: unit, calendar: calendar)
        }
        return stats
    }

    private static func count(_ leaders: inout [String: Leader], key: String, seconds: Int, make: () -> Leader) {
        var leader = leaders[key] ?? make()
        leader.plays += 1
        leader.seconds += seconds
        leaders[key] = leader
    }

    private static func ranked(
        _ leaders: some Sequence<Leader>, limit: Int, by weight: (Leader) -> (Int, Int)
    ) -> [Leader] {
        Array(
            leaders
                .sorted { first, second in
                    let (left, right) = (weight(first), weight(second))
                    if left != right { return left > right }
                    return (first.name, first.id) < (second.name, second.id)
                }
                .prefix(limit)
        )
    }

    private static func streak(in days: Set<Date>, calendar: Calendar) -> Int {
        func day(_ offset: Int, from day: Date) -> Date? {
            calendar.date(byAdding: .day, value: offset, to: day).map(calendar.startOfDay(for:))
        }
        var longest = 0
        for start in days {
            if let before = day(-1, from: start), days.contains(before) { continue }
            var length = 1
            var cursor = start
            while let next = day(1, from: cursor), days.contains(next) {
                length += 1
                cursor = next
            }
            longest = max(longest, length)
        }
        return longest
    }

    private static let timelineLimit = 400

    private static func filled(
        _ buckets: [Date: Bucket], from first: Date, to last: Date, unit: Calendar.Component, calendar: Calendar
    ) -> [Bucket] {
        var result: [Bucket] = []
        var cursor = calendar.dateInterval(of: unit, for: first)?.start ?? first
        while cursor <= last, result.count < timelineLimit {
            result.append(buckets[cursor] ?? Bucket(start: cursor))
            guard let step = calendar.date(byAdding: unit, value: 1, to: cursor) else { break }
            let next = calendar.dateInterval(of: unit, for: step)?.start ?? step
            guard next > cursor else { break }
            cursor = next
        }
        return result
    }
}
