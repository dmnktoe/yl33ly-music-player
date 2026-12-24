import Foundation
import LibraryStore

public nonisolated struct ResumePoint: Codable, Equatable, Sendable {
    public private(set) var albumID: String
    private(set) var trackID: String?
    private(set) var position: TimeInterval
    public private(set) var date: Date

    init(albumID: String, trackID: String?, position: TimeInterval, date: Date) {
        self.albumID = albumID
        self.trackID = trackID
        self.position = position
        self.date = date
    }

    static let listeningThreshold: TimeInterval = 30

    static func threshold(duration: Int) -> TimeInterval {
        duration > 0 ? min(Double(duration) / 2, listeningThreshold) : listeningThreshold
    }

    static func updated(
        _ current: ResumePoint?, track: TrackRow, position: TimeInterval, listened: TimeInterval, at date: Date
    ) -> ResumePoint? {
        guard let albumID = track.albumID else { return current }
        guard current?.albumID == albumID || listened >= threshold(duration: track.duration) else { return current }
        return ResumePoint(albumID: albumID, trackID: track.id, position: position, date: date)
    }

    func moved(to position: TimeInterval, in track: TrackRow) -> ResumePoint {
        guard trackID == track.id else { return self }
        var point = self
        point.position = position
        return point
    }

    func finished(_ track: TrackRow, albumTrackIDs: [String], at date: Date) -> ResumePoint {
        guard trackID == track.id else { return self }
        let next = albumTrackIDs.firstIndex(of: track.id).map { $0 + 1 }
        return ResumePoint(
            albumID: albumID, trackID: next.flatMap { albumTrackIDs.indices.contains($0) ? albumTrackIDs[$0] : nil },
            position: 0, date: date
        )
    }

    func start(in albumTrackIDs: [String]) -> (index: Int, position: TimeInterval) {
        guard let trackID, let index = albumTrackIDs.firstIndex(of: trackID) else { return (0, 0) }
        return (index, position)
    }

    // MARK: - Storage

    @MainActor static func load(serverID: String, from defaults: UserDefaults) -> ResumePoint? {
        defaults.data(forKey: key(serverID)).flatMap { try? JSONDecoder().decode(ResumePoint.self, from: $0) }
    }

    @MainActor func save(serverID: String, to defaults: UserDefaults) {
        defaults.set(try? JSONEncoder().encode(self), forKey: Self.key(serverID))
    }

    @MainActor static func remove(serverID: String, from defaults: UserDefaults) {
        defaults.removeObject(forKey: key(serverID))
    }

    @MainActor private static func key(_ serverID: String) -> String {
        "\(SettingsKey.resumePoint).\(serverID)"
    }
}
