import Foundation

public enum TrackFacet: Hashable, Sendable {
    case mood(TrackMood)
    case genre(String)
}

public struct TrackFacets: Sendable, Equatable {
    public private(set) var all: [TrackFacet] = []
    private var trackIDs: [TrackFacet: Set<String>] = [:]

    public init() {}

    public init(_ rows: [TrackRow], tags: [String: [String]] = [:]) {
        var known: [String: Set<TrackMood>] = [:]
        var found: [TrackFacet: Set<String>] = [:]
        let songs = Set(rows.map(\.id)).count
        for row in rows {
            let genres = row.genreList
            for genre in genres { found[.genre(genre), default: []].insert(row.id) }
            var moods = Set<TrackMood>()
            for label in genres + row.moodList + (tags[row.id] ?? []) {
                let matches = known[label] ?? TrackMood.moods(of: [label])
                known[label] = matches
                moods.formUnion(matches)
            }
            if !moods.contains(.chill) { moods.formUnion(TrackMood.moods(of: [], bpm: row.bpm)) }
            for mood in moods { found[.mood(mood), default: []].insert(row.id) }
        }
        let useful = found.filter { $0.value.count >= Self.minimumSongs && $0.value.count < songs }
        let moods = TrackMood.allCases.map(TrackFacet.mood)
            .filter { useful[$0] != nil }
            .sorted { useful[$0]!.count > useful[$1]!.count }
        let genres = useful.keys
            .compactMap { facet in if case .genre(let name) = facet { name } else { nil } }
            .sorted { (useful[.genre($1)]!.count, $0) < (useful[.genre($0)]!.count, $1) }
        all = moods + genres.prefix(Self.genreLimit).map(TrackFacet.genre)
        trackIDs = useful.filter { all.contains($0.key) }
    }

    @concurrent
    public static func make(_ rows: [TrackRow], tags: [String: [String]]) async -> TrackFacets {
        TrackFacets(rows, tags: tags)
    }

    public func contains(_ trackID: String, in facet: TrackFacet?) -> Bool {
        guard let facet, let members = trackIDs[facet] else { return true }
        return members.contains(trackID)
    }

    private static let minimumSongs = 3
    private static let genreLimit = 8
}
