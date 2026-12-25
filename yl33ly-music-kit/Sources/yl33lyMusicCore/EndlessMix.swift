import Foundation
import LibraryStore
import NavidromeKit
import OSLog

public nonisolated struct EndlessMix: Sendable, Equatable {
    public let name: String
    public let artistKey: String
    private var offered: Set<String>

    static let batch = 25
    static let lowWater = 10
    static let seedCount = 3
    static let artistWindow = 8
    static let artistLimit = 2

    init(name: String, artistKey: String, seed: TrackRow) {
        self.name = name
        self.artistKey = artistKey
        offered = [seed.id]
    }

    static func needsMore(upcoming: Int) -> Bool { upcoming < lowWater }

    mutating func pick(from candidates: [TrackRow], after tail: [TrackRow]) -> [String] {
        var seen = offered
        var pool = candidates.filter { seen.insert($0.id).inserted }
        var artists = tail.map(\.artistSort)
        var picked: [String] = []
        while picked.count < Self.batch {
            let recent = artists.suffix(Self.artistWindow - 1)
            let next = pool.firstIndex { row in
                row.artistSort.isEmpty || recent.count(where: { $0 == row.artistSort }) < Self.artistLimit
            }
            guard let next else { break }
            let row = pool.remove(at: next)
            artists.append(row.artistSort)
            picked.append(row.id)
        }
        offered.formUnion(picked)
        return picked
    }

    static func interleaved(_ lists: [[TrackRow]]) -> [TrackRow] {
        let longest = lists.map(\.count).max() ?? 0
        return (0..<longest).flatMap { index in
            lists.compactMap { $0.indices.contains(index) ? $0[index] : nil }
        }
    }
}

extension AppModel.Session {
    private static let endlessLog = Logger(subsystem: AppProfile.bundleID, category: "Playback")

    public func startEndlessMix(from track: TrackRow) {
        startEndlessMix(named: track.title, artistKey: track.linkedArtists.first?.key ?? track.albumArtistKey, seed: track, similarTo: track.id)
    }

    public func startEndlessMix(artistKey: String, name: String) {
        guard let seed = TrackFilter(artistKey: artistKey).apply(to: content.tracks).randomElement() else { return }
        startEndlessMix(named: name, artistKey: artistKey, seed: seed, similarTo: ArtistKey.serverID(artistKey) ?? seed.id)
    }

    private func startEndlessMix(named name: String, artistKey: String, seed: TrackRow, similarTo id: String) {
        let (client, content) = (client, content)
        playback.play(EndlessMix(name: name, artistKey: artistKey, seed: seed), seed: seed) { _ in
            let suggested = await Self.suggestions(similarTo: id, client: client, content: content) ?? []
            guard suggested.isEmpty, !Task.isCancelled else { return suggested }
            return await Self.localSuggestions(for: [seed], content: content)
        } source: { played in
            var lists: [[TrackRow]] = []
            for track in played {
                guard let found = await Self.suggestions(similarTo: track.id, client: client, content: content) else { return [] }
                lists.append(found)
            }
            let merged = EndlessMix.interleaved(lists)
            guard merged.isEmpty else { return merged }
            return await Self.localSuggestions(for: played, content: content)
        }
    }

    private static func suggestions(
        similarTo id: String, client: SubsonicClient, content: LibraryContent
    ) async -> [TrackRow]? {
        guard AppProfile.demoTrackCount == nil else { return [] }
        do {
            let songs = try await client.similarSongs(id: id, count: TrackMix.limit)
            return content.rows(for: songs.map(\.id))
        } catch is CancellationError {
            return nil
        } catch {
            endlessLog.error("Suggestions not loaded: \(NavidromeError.logDescription(of: error), privacy: .public)")
            return nil
        }
    }

    private static func localSuggestions(for seeds: [TrackRow], content: LibraryContent) async -> [TrackRow] {
        let tracks = content.tracks
        var lists: [[TrackRow]] = []
        for seed in seeds {
            let ids = await localIDs(seed: seed, tracks: tracks)
            lists.append(content.rows(for: ids.dropFirst()))
        }
        return EndlessMix.interleaved(lists)
    }

    @concurrent
    private nonisolated static func localIDs(seed: TrackRow, tracks: [TrackRow]) async -> [String] {
        TrackMix.local(seed: seed, in: tracks)
    }
}
