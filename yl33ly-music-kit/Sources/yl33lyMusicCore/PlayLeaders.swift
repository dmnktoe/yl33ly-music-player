import LibraryStore

public nonisolated enum PlayRanking: Hashable, Sendable {
    case songs, artists

    public static let minimumArtists = 3
}

public nonisolated struct PlayLeader: Sendable, Identifiable, Equatable {
    public var id: String
    public var name: String
    public var plays: Int

    public static func artists(of rows: [TrackRow], limit: Int = .max) -> [PlayLeader] {
        var byArtist: [String: PlayLeader] = [:]
        for row in rows where !row.isCompilation {
            let key = row.albumArtistKey
            byArtist[key, default: PlayLeader(id: key, name: row.albumArtist, plays: 0)].plays += row.playCount
        }
        return Array(
            byArtist.values
                .sorted { first, second in
                    if first.plays != second.plays { return first.plays > second.plays }
                    return (first.name, first.id) < (second.name, second.id)
                }
                .prefix(limit)
        )
    }
}
