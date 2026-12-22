import Foundation
import NavidromeKit

public actor PlayHistory {
    public struct Play: Codable, Sendable, Hashable {
        public var trackID: String
        public var playedAt: Int

        public init(trackID: String, playedAt: Int) {
            self.trackID = trackID
            self.playedAt = playedAt
        }
    }

    public struct Snapshot: Sendable, Equatable {
        public var plays: [Play]
        public var start: Date
    }

    private struct Local: Codable {
        var start: Date
        var plays: [Play]
    }

    private static let overlap = 30 * 24 * 60 * 60

    private let localURL: URL
    private let serverURL: URL
    private var local: Local
    private var server: [Play]?

    public init(location: LibraryLocation) {
        self.init(directory: location.supportDirectory)
    }

    init(directory: URL, now: Date = Date()) {
        localURL = directory.appending(path: "play-history.json")
        serverURL = directory.appending(path: "play-history-server.json")
        server = Self.load([Play].self, from: serverURL)
        if let stored = Self.load(Local.self, from: localURL) {
            local = stored
        } else {
            local = Local(start: now, plays: [])
            Self.save(local, to: localURL)
        }
    }

    public var snapshot: Snapshot {
        guard let server, let first = server.first else { return Snapshot(plays: local.plays, start: local.start) }
        let known = Set(server)
        return Snapshot(
            plays: server + local.plays.filter { !Self.contains($0, in: known) },
            start: min(local.start, Date(timeIntervalSince1970: TimeInterval(first.playedAt)))
        )
    }

    public func record(trackID: String, at date: Date) {
        local.plays.append(Play(trackID: trackID, playedAt: Int(date.timeIntervalSince1970)))
        Self.save(local, to: localURL)
    }

    public func refresh(using client: SubsonicClient) async throws {
        let since = max(0, (server?.last?.playedAt ?? 0) - Self.overlap)
        guard let loaded = try await client.playHistory(since: since) else { return }
        merge(loaded.map { Play(trackID: $0.songID, playedAt: $0.playedAt) })
    }

    func merge(_ plays: [Play]) {
        let known = Set(server ?? []).union(plays)
        if known.count != server?.count {
            let sorted = known.sorted { ($0.playedAt, $0.trackID) < ($1.playedAt, $1.trackID) }
            server = sorted
            Self.save(sorted, to: serverURL)
        }
        let pending = local.plays.filter { !Self.contains($0, in: known) }
        if pending.count != local.plays.count {
            local.plays = pending
            Self.save(local, to: localURL)
        }
    }

    private static func contains(_ play: Play, in known: Set<Play>) -> Bool {
        (-1...1).contains { known.contains(Play(trackID: play.trackID, playedAt: play.playedAt + $0)) }
    }

    private static func load<Value: Decodable>(_ type: Value.Type, from url: URL) -> Value? {
        (try? Data(contentsOf: url)).flatMap { try? JSONDecoder().decode(type, from: $0) }
    }

    private static func save(_ value: some Encodable, to url: URL) {
        do {
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(value).write(to: url, options: .atomic)
        } catch {
        }
    }
}
