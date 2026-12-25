import Foundation
import LibraryStore

public nonisolated struct FavoritesArrangement: Sendable {
    public enum Order: String, CaseIterable, Identifiable, Sendable {
        case dateStarred, title, artist, album, playCount

        public var id: String { rawValue }

        public var title: String {
            switch self {
            case .dateStarred: String(localized: "Recently Favorited")
            case .title: String(localized: "Title")
            case .artist: String(localized: "Artist")
            case .album: String(localized: "Album")
            case .playCount: String(localized: "Most Played")
            }
        }
    }

    public var rows: [TrackRow] = []
    public var coverIDs: [String] = []
    public var duration = 0

    public init() {}

    public var cover: TrackRow? { rows.first { $0.coverArt != nil } ?? rows.first }

    @concurrent
    public static func arrange(_ tracks: [TrackRow], order: Order) async -> FavoritesArrangement {
        make(tracks, order: order)
    }

    public static func make(_ tracks: [TrackRow], order: Order) -> FavoritesArrangement {
        let starred = tracks.filter(\.isStarred)
        var arrangement = FavoritesArrangement()
        switch order {
        case .dateStarred:
            let tieBreak = TrackSort(.albumArtist)
            arrangement.rows = starred.sorted { first, second in
                let firstDate = first.dateStarred ?? .distantFuture
                let secondDate = second.dateStarred ?? .distantFuture
                if firstDate != secondDate { return firstDate > secondDate }
                return tieBreak.compare(first, second) == .orderedAscending
            }
        case .title:
            arrangement.rows = starred.sorted(using: TrackSort(.title))
        case .artist:
            arrangement.rows = starred.sorted(using: TrackSort(.artist))
        case .album:
            arrangement.rows = starred.sorted(using: TrackSort(.album))
        case .playCount:
            arrangement.rows = starred.sorted(using: TrackSort(.playCount, order: .reverse))
        }

        var seenCovers = Set<String>()
        for row in arrangement.rows {
            guard let cover = row.coverArt, seenCovers.insert(cover).inserted else { continue }
            arrangement.coverIDs.append(cover)
            if arrangement.coverIDs.count == coverLimit { break }
        }

        arrangement.duration = arrangement.rows.reduce(0) { $0 + $1.duration }
        return arrangement
    }

    private static let coverLimit = 12
}
