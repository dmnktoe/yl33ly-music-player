import Foundation
import LibraryStore
import NavidromeKit
import Observation

@Observable
public final class MissingTracksLookup {
    public nonisolated struct Request: Equatable, Sendable {
        let id: UUID
        let retry: Int
    }

    private enum Phase {
        case idle, loading, busy, failed
        case loaded([ReleaseTrack])
    }

    public private(set) var release: Album?
    public private(set) var albumRetry = 0
    public var choice: Bool?
    public var isAllowed = true
    private var albumLookupFailed = false
    private var releaseRetry = 0
    private var phase = Phase.idle
    @ObservationIgnored private var loadedID: UUID?

    public init() {}

    public var musicBrainzID: UUID? {
        release?.musicBrainzID.flatMap { UUID(uuidString: $0.trimmingCharacters(in: .whitespacesAndNewlines)) }
    }

    public var releaseURL: URL? {
        musicBrainzID.flatMap { URL(string: "https://musicbrainz.org/release/\($0.uuidString.lowercased())") }
    }

    public var isAvailable: Bool { isAllowed && musicBrainzID != nil }

    public func isShown(byDefault: Bool) -> Bool { isAllowed && (choice ?? byDefault) }

    public func request(byDefault: Bool) -> Request? {
        guard isShown(byDefault: byDefault), let musicBrainzID else { return nil }
        return Request(id: musicBrainzID, retry: releaseRetry)
    }

    public func loadAlbum(_ fetch: () async throws -> Album) async {
        albumLookupFailed = false
        do {
            let album = try await fetch()
            guard !Task.isCancelled else { return }
            release = album
        } catch {
            guard !Task.isCancelled else { return }
            albumLookupFailed = true
        }
    }

    public func loadTracks(
        for request: Request?, fetch: (UUID) async throws -> [ReleaseTrack] = { try await MusicBrainz.tracks(releaseID: $0) }
    ) async {
        guard let request else {
            phase = .idle
            return
        }
        if case .loaded = phase, loadedID == request.id { return }
        phase = .loading
        do {
            let tracks = try await fetch(request.id)
            guard !Task.isCancelled else { return }
            phase = .loaded(tracks)
            loadedID = request.id
        } catch MusicBrainzError.busy {
            guard !Task.isCancelled else { return }
            phase = .busy
        } catch {
            guard !Task.isCancelled else { return }
            phase = .failed
        }
    }

    public func match(_ tracks: [TrackRow], byDefault: Bool) -> ReleaseTrackMatch? {
        guard isShown(byDefault: byDefault), case .loaded(let released) = phase else { return nil }
        return ReleaseTrackMatch.compare(tracks, with: released)
    }

    public func canRetry(byDefault: Bool) -> Bool {
        if albumLookupFailed { return true }
        guard isShown(byDefault: byDefault) else { return false }
        switch phase {
        case .busy, .failed: return true
        default: return false
        }
    }

    public func retry() {
        if albumLookupFailed {
            albumRetry += 1
        } else {
            releaseRetry += 1
        }
    }

    public func status(of tracks: [TrackRow], byDefault: Bool) -> String? {
        if albumLookupFailed {
            return String(localized: "Couldn’t load the album’s release information.")
        }
        guard release != nil else { return String(localized: "Checking album metadata…") }
        guard musicBrainzID != nil else { return String(localized: "This album has no MusicBrainz release ID.") }
        guard isAllowed else { return String(localized: "MusicBrainz is turned off in Settings under Integrations.") }
        guard isShown(byDefault: byDefault) else { return nil }

        switch phase {
        case .idle, .loading:
            return String(localized: "Checking MusicBrainz…")
        case .busy:
            return String(localized: "MusicBrainz is busy right now. Try again in a moment.")
        case .failed:
            return String(localized: "Couldn’t load the MusicBrainz track list.")
        case .loaded:
            switch match(tracks, byDefault: byDefault) {
            case .ambiguous:
                return String(localized: "The tracks in your library couldn’t be matched to this edition.")
            case .matched(let missing, _) where missing.count == 1:
                return String(localized: "1 missing track is dimmed in the list.")
            case .matched(let missing, _) where !missing.isEmpty:
                return String(localized: "\(missing.count) missing tracks are dimmed in the list.")
            default:
                return String(localized: "All tracks from this edition are in your library.")
            }
        }
    }
}
