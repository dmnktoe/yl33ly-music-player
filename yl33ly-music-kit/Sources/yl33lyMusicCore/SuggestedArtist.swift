import Foundation
import LibraryStore
import NavidromeKit

public nonisolated struct SuggestedArtist: Codable, Hashable, Identifiable, Sendable {
    public let id: String
    public let name: String
    public let comment: String
    public let basedOn: String

    public var link: ArtistLink? {
        URL(string: "https://musicbrainz.org/artist/\(id)").map { ArtistLink(service: .musicBrainz, url: $0) }
    }
}

public nonisolated struct RelatedArtists: Equatable, Sendable {
    public struct Known: Hashable, Identifiable, Sendable {
        public let id: String
        public let name: String
    }

    public var known: [Known] = []
    public var suggested: [SuggestedArtist] = []

    public var isEmpty: Bool { known.isEmpty && suggested.isEmpty }

    public init() {}
}

nonisolated struct LibraryArtists: Sendable {
    private var byKey: [String: RelatedArtists.Known] = [:]
    private var byName: [String: RelatedArtists.Known] = [:]
    private var byMusicBrainzID: [String: RelatedArtists.Known] = [:]
    private var musicBrainzIDs: [String: String] = [:]

    init(_ artists: [RelatedArtists.Known], musicBrainzIDs ids: [String: String] = [:]) {
        for artist in artists {
            byKey[artist.id] = artist
            byName[SortKey.fold(artist.name)] = artist
            guard let id = ids[artist.id].flatMap({ UUID(uuidString: $0) })?.uuidString.lowercased() else { continue }
            byMusicBrainzID[id] = artist
            musicBrainzIDs[artist.id] = id
        }
    }

    func artist(key: String) -> RelatedArtists.Known? { byKey[key] }

    func artist(musicBrainzID: String, name: String) -> RelatedArtists.Known? {
        byMusicBrainzID[musicBrainzID.lowercased()] ?? byName[SortKey.fold(name)]
    }

    func musicBrainzID(key: String) -> String? { musicBrainzIDs[key] }
}

nonisolated struct SimilarArtistEntry: Decodable, Sendable {
    let id: String
    let name: String
    let comment: String?
    let reference: String

    enum CodingKeys: String, CodingKey {
        case name, comment
        case id = "artist_mbid"
        case reference = "reference_mbid"
    }

    static func request(artistIDs: [String]) throws -> URLRequest {
        var request = URLRequest(url: endpoint, timeoutInterval: 20)
        request.httpMethod = "POST"
        request.httpBody = try JSONEncoder().encode([Body(artistIDs: artistIDs)])
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        return request
    }

    static func suggestions(from entries: [SimilarArtistEntry], seeds: [String: String], library: LibraryArtists) -> [SuggestedArtist] {
        var order: [String] = []
        var groups: [String: [SuggestedArtist]] = [:]
        for entry in entries {
            guard let seed = seeds[entry.reference], library.artist(musicBrainzID: entry.id, name: entry.name) == nil else { continue }
            if groups[entry.reference] == nil { order.append(entry.reference) }
            groups[entry.reference, default: []].append(
                SuggestedArtist(id: entry.id, name: entry.name, comment: entry.comment ?? "", basedOn: seed)
            )
        }
        var seen: Set<String> = []
        var result: [SuggestedArtist] = []
        let longest = groups.values.map(\.count).max() ?? 0
        for index in 0..<longest {
            for reference in order {
                guard let group = groups[reference], index < group.count, seen.insert(group[index].id).inserted else { continue }
                result.append(group[index])
            }
        }
        return result
    }

    private struct Body: Encodable {
        let artistIDs: [String]
        let algorithm = "session_based_days_7500_session_300_contribution_5_threshold_10_limit_100_filter_True_skip_30"

        enum CodingKeys: String, CodingKey {
            case algorithm
            case artistIDs = "artist_mbids"
        }
    }

    private static let endpoint = URL(string: "https://labs.api.listenbrainz.org/similar-artists/json")!
}
