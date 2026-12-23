import Foundation
import LibraryStore

public nonisolated struct ReleaseDate: Codable, Hashable, Sendable {
    public let year: Int
    public let month: Int?
    public let day: Int?

    public init?(_ text: String) {
        let parts = text.split(separator: "-").map { Int($0) }
        guard let first = parts.first, let year = first, year > 0 else { return nil }
        self.year = year
        month = parts.count > 1 ? parts[1].flatMap { (1...12).contains($0) ? $0 : nil } : nil
        day = month != nil && parts.count > 2 ? parts[2].flatMap { (1...31).contains($0) ? $0 : nil } : nil
    }

    var start: Date {
        Self.calendar.date(from: DateComponents(year: year, month: month ?? 1, day: day ?? 1)) ?? .distantPast
    }

    public func formatted(locale: Locale = .current) -> String {
        let style = Date.FormatStyle(locale: locale, calendar: Self.calendar, timeZone: .gmt)
        if day != nil { return start.formatted(style.day().month(.abbreviated).year()) }
        if month != nil { return start.formatted(style.month(.wide).year()) }
        return start.formatted(style.year())
    }

    static func text(for date: Date) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    private static let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar
    }()
}

public nonisolated struct NewRelease: Codable, Hashable, Identifiable, Sendable {
    public enum Kind: String, Codable, Sendable {
        case album = "Album"
        case ep = "EP"
        case single = "Single"

        public var title: String {
            switch self {
            case .album: String(localized: "Album")
            case .ep: String(localized: "EP")
            case .single: String(localized: "Single")
            }
        }
    }

    public let id: String
    public let title: String
    public let artist: String
    public let artistKey: String
    public let kind: Kind
    public let date: ReleaseDate

    public var url: URL? { URL(string: "https://musicbrainz.org/release-group/\(id)") }

    func isUpcoming(on now: Date) -> Bool { date.start > now }

    func matches(_ album: AlbumRow) -> Bool {
        guard album.artistKey == artistKey else { return false }
        let wanted = Self.comparable(title)
        let owned = Self.comparable(album.name)
        return owned == wanted || Self.editionMarks.contains { owned.hasPrefix(wanted + $0) }
    }

    private static func comparable(_ text: String) -> String {
        SortKey.fold(text).replacingOccurrences(of: "’", with: "'").replacingOccurrences(of: "‐", with: "-")
    }

    private static let editionMarks = [" (", " [", " - "]
}

public nonisolated struct NewReleaseItem: Identifiable, Hashable, Sendable {
    public let release: NewRelease
    public let isUpcoming: Bool
    public let albumID: String?
    public let coverID: String?

    public var id: String { release.id }
    public var detail: String { "\(release.date.formatted()) · \(release.kind.title)" }

    public var badge: String? {
        if albumID != nil { return String(localized: "In Library") }
        return isUpcoming ? String(localized: "Upcoming") : nil
    }

    @concurrent
    static func arrange(_ releases: [NewRelease], albums: [AlbumRow], covers: ArtistCovers, now: Date) async -> [NewReleaseItem] {
        let owned = Dictionary(grouping: albums, by: \.artistKey)
        let items = releases.map { release in
            let album = owned[release.artistKey]?.first { release.matches($0) }
            return NewReleaseItem(
                release: release, isUpcoming: release.isUpcoming(on: now), albumID: album?.id,
                coverID: album?.coverArt ?? covers.coverArt(artistKey: release.artistKey)
            )
        }
        let upcoming = items.filter(\.isUpcoming)
            .sorted { ($0.release.date.start, $0.id) < ($1.release.date.start, $1.id) }
            .prefix(upcomingLimit)
        let recent = items.filter { !$0.isUpcoming }
            .sorted { ($0.release.date.start, $0.id) > ($1.release.date.start, $1.id) }
        return Array((Array(upcoming) + recent).prefix(limit))
    }

    static let limit = 20
    static let upcomingLimit = 10
}

nonisolated enum FollowedArtists {
    static let limit = 40
    private static let favoriteLimit = 20

    @concurrent
    static func pick(from tracks: [TrackRow]) async -> [String] {
        var plays: [String: Int] = [:]
        var starred: [String: Int] = [:]
        for track in tracks where !track.isCompilation && !track.albumArtist.isEmpty {
            plays[track.albumArtistKey, default: 0] += track.playCount
            if track.isStarred { starred[track.albumArtistKey, default: 0] += 1 }
        }
        var result = Array(ranked(starred).prefix(favoriteLimit))
        let known = Set(result)
        result += ranked(plays).lazy.filter { !known.contains($0) }.prefix(limit - result.count)
        return result
    }

    private static func ranked(_ counts: [String: Int]) -> [String] {
        counts.filter { $0.value > 0 }
            .sorted { ($1.value, $0.key) < ($0.value, $1.key) }
            .map(\.key)
    }
}

nonisolated struct ReleaseGroupSearch {
    static let artistsPerRequest = 20
    private static let recentDays = 90
    private static let upcomingDays = 365

    static func url(artistIDs: [String], now: Date) -> URL? {
        guard !artistIDs.isEmpty else { return nil }
        let first = ReleaseDate.text(for: now.addingTimeInterval(-Double(recentDays) * 86_400))
        let last = ReleaseDate.text(for: now.addingTimeInterval(Double(upcomingDays) * 86_400))
        var components = URLComponents(string: "https://musicbrainz.org/ws/2/release-group")
        components?.queryItems = [
            URLQueryItem(
                name: "query",
                value: "arid:(\(artistIDs.joined(separator: " OR "))) AND primarytype:(album OR ep OR single) AND firstreleasedate:[\(first) TO \(last)]"
            ),
            URLQueryItem(name: "fmt", value: "json"),
            URLQueryItem(name: "limit", value: "100"),
        ]
        return components?.url
    }

    static func decode(_ data: Data, artistKeys: [String: String]) throws -> [NewRelease] {
        try JSONDecoder().decode(Response.self, from: data).groups.compactMap { group in
            guard group.secondaryTypes?.isEmpty ?? true,
                  let kind = group.primaryType.flatMap({ NewRelease.Kind(rawValue: $0) }),
                  let date = group.firstReleaseDate.flatMap({ ReleaseDate($0) }),
                  let key = group.credits.lazy.compactMap({ artistKeys[$0.artist.id.lowercased()] }).first else { return nil }
            return NewRelease(
                id: group.id, title: group.title, artist: group.credits.map { $0.name + ($0.joinPhrase ?? "") }.joined(),
                artistKey: key, kind: kind, date: date
            )
        }
    }

    private struct Response: Decodable {
        struct Group: Decodable {
            struct Credit: Decodable {
                struct Artist: Decodable {
                    let id: String
                }

                let name: String
                let joinPhrase: String?
                let artist: Artist

                enum CodingKeys: String, CodingKey {
                    case name, artist
                    case joinPhrase = "joinphrase"
                }
            }

            let id: String
            let title: String
            let primaryType: String?
            let secondaryTypes: [String]?
            let firstReleaseDate: String?
            let credits: [Credit]

            enum CodingKeys: String, CodingKey {
                case id, title
                case primaryType = "primary-type"
                case secondaryTypes = "secondary-types"
                case firstReleaseDate = "first-release-date"
                case credits = "artist-credit"
            }
        }

        let groups: [Group]

        enum CodingKeys: String, CodingKey {
            case groups = "release-groups"
        }
    }
}
