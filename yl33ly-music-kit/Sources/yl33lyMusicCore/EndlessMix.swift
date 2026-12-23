import Foundation
import LibraryStore
import NavidromeKit
import OSLog

public nonisolated struct EndlessMix: Sendable, Equatable {
    public let name: String
    private var offered: Set<String> = []

    static let batch = 25
    static let lowWater = 10
    static let seedCount = 3
    static let artistWindow = 8
    static let artistLimit = 2

    init(name: String) {
        self.name = name
    }

    static func needsMore(upcoming: Int) -> Bool { upcoming < lowWater }

    mutating func start(with seed: TrackRow, candidates: [TrackRow]) -> [String] {
        offered.insert(seed.id)
        return [seed.id] + pick(from: candidates, after: [seed])
    }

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

    public func startEndlessMix(from track: TrackRow) async {
        await startEndlessMix(named: track.title, seed: track, similarTo: track.id)
    }

    public func startEndlessMix(artistKey: String, name: String) async {
        guard let seed = TrackFilter(artistKey: artistKey).apply(to: content.tracks).randomElement() else { return }
        await startEndlessMix(named: name, seed: seed, similarTo: ArtistKey.serverID(artistKey) ?? seed.id)
    }

    private func startEndlessMix(named name: String, seed: TrackRow, similarTo id: String) async {
        let (client, content) = (client, content)
        let suggested = await Self.suggestions(similarTo: id, client: client, content: content) ?? []
        guard !Task.isCancelled else { return }
        var candidates = suggested
        if candidates.isEmpty { candidates = await Self.localSuggestions(for: [seed], content: content) }
        var mix = EndlessMix(name: name)
        let ids = mix.start(with: seed, candidates: candidates)
        guard ids.count > 1 else {
            playback.notices.post(.noSimilarSongs)
            return
        }
        playback.play(mix, trackIDs: ids) { played in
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
            endlessLog.error("Suggestions not loaded: \(String(describing: error), privacy: .public)")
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
