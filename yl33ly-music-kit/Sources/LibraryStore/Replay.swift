import Foundation

public enum ReplayPeriod: Hashable, Sendable, Identifiable {
    case allTime
    case month(year: Int, month: Int)
    case year(Int)

    public var id: Self { self }

    public func interval(in calendar: Calendar) -> DateInterval? {
        switch self {
        case .allTime:
            return nil
        case .month(let year, let month):
            return calendar.date(from: DateComponents(year: year, month: month)).flatMap { calendar.dateInterval(of: .month, for: $0) }
        case .year(let year):
            return calendar.date(from: DateComponents(year: year)).flatMap { calendar.dateInterval(of: .year, for: $0) }
        }
    }

    public static func available(since start: Date, now: Date, calendar: Calendar) -> [ReplayPeriod] {
        var result: [ReplayPeriod] = [.allTime]
        for back in 0...1 {
            guard let date = calendar.date(byAdding: .month, value: -back, to: now),
                  let interval = calendar.dateInterval(of: .month, for: date), interval.end > start else { continue }
            let parts = calendar.dateComponents([.year, .month], from: date)
            if let year = parts.year, let month = parts.month { result.append(.month(year: year, month: month)) }
        }
        let years = calendar.component(.year, from: min(start, now))...calendar.component(.year, from: now)
        return result + years.reversed().map { .year($0) }
    }
}

public struct Replay: Sendable, Equatable {
    public struct Entry: Sendable, Equatable, Identifiable {
        public let id: String
        public let title: String
        public let subtitle: String
        public let coverID: String?
        public var plays: Int
    }

    public private(set) var plays = 0
    public private(set) var seconds = 0
    public private(set) var songs: [Entry] = []
    public private(set) var albums: [Entry] = []
    public private(set) var artists: [Entry] = []
    public private(set) var genres: [Entry] = []

    public var isEmpty: Bool { plays == 0 }

    public static let limit = 10

    public init() {}

    @concurrent
    public static func allTime(tracks: [TrackRow], covers: ArtistCovers) async -> Replay {
        Replay(tracks: tracks, covers: covers) { $0.playCount }
    }

    @concurrent
    public static func during(
        _ interval: DateInterval, plays: [PlayHistory.Play], tracks: [TrackRow], covers: ArtistCovers
    ) async -> Replay {
        let range = Int(interval.start.timeIntervalSince1970)..<Int(interval.end.timeIntervalSince1970)
        var counts: [String: Int] = [:]
        for play in plays where range.contains(play.playedAt) { counts[play.trackID, default: 0] += 1 }
        return Replay(tracks: tracks, covers: covers) { counts[$0.id] ?? 0 }
    }

    init(tracks: [TrackRow], covers: ArtistCovers, playCount: (TrackRow) -> Int) {
        var songs: [Entry] = []
        var albums: [String: Entry] = [:]
        var artists: [String: Entry] = [:]
        var genres: [String: Entry] = [:]
        for track in tracks {
            let count = playCount(track)
            guard count > 0 else { continue }
            plays += count
            seconds += count * track.duration
            songs.append(Entry(id: track.id, title: track.title, subtitle: track.artist, coverID: track.coverArt, plays: count))
            if let id = track.albumID {
                let entry = Entry(id: id, title: track.album, subtitle: track.albumArtist, coverID: track.coverArt, plays: 0)
                albums[id, default: entry].plays += count
            }
            for credit in track.artistCredits {
                let entry = Entry(
                    id: credit.key, title: credit.name, subtitle: "", coverID: covers.coverArt(artistKey: credit.key), plays: 0
                )
                artists[credit.key, default: entry].plays += count
            }
            for genre in GenreList.split(track.genresJoined) {
                genres[genre, default: Entry(id: genre, title: genre, subtitle: "", coverID: nil, plays: 0)].plays += count
            }
        }
        self.songs = Self.top(songs)
        self.albums = Self.top(albums.values)
        self.artists = Self.top(artists.values)
        self.genres = Self.top(genres.values)
    }

    private static func top(_ entries: some Sequence<Entry>) -> [Entry] {
        Array(
            entries
                .sorted { first, second in
                    first.plays == second.plays ? (first.title, first.id) < (second.title, second.id) : first.plays > second.plays
                }
                .prefix(limit)
        )
    }
}
