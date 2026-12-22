import Foundation
import LibraryStore
import NavidromeKit
import OSLog

extension AppModel.Session {
    private static let mixLog = Logger(subsystem: AppProfile.bundleID, category: "Playback")

    public func playSimilar(to track: TrackRow) async {
        guard let ids = await similarMix(to: track) else { return }
        playback.play(trackIDs: ids, startAt: 0)
    }

    public func createSimilarPlaylist(to track: TrackRow) async -> String? {
        guard let ids = await similarMix(to: track) else { return nil }
        return await playlists.create(namedLike: track.title, trackIDs: ids)
    }

    private func similarMix(to track: TrackRow) async -> [String]? {
        var suggestions: [String] = []
        if AppProfile.demoTrackCount == nil {
            do {
                suggestions = try await client.similarSongs(id: track.id, count: TrackMix.limit).map(\.id)
            } catch is CancellationError {
                return nil
            } catch {
                Self.mixLog.error("Similar songs not loaded: \(String(describing: error), privacy: .public)")
            }
        }
        let known = Set(content.rows(for: suggestions).map(\.id))
        var ids = TrackMix.fromSuggestions(seedID: track.id, suggestionIDs: suggestions, knownIDs: known)
        let fromServer = !ids.isEmpty
        if !fromServer {
            ids = await Self.localMix(seed: track, tracks: content.tracks)
        }
        Self.mixLog.info("Similar songs: \(ids.count) tracks, from the server=\(fromServer)")
        guard !ids.isEmpty else {
            playback.notices.post(.noSimilarSongs)
            return nil
        }
        return ids
    }

    @concurrent
    private nonisolated static func localMix(seed: TrackRow, tracks: [TrackRow]) async -> [String] {
        TrackMix.local(seed: seed, in: tracks)
    }
}

