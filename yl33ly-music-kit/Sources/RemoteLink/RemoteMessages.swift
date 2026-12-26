import Foundation

public struct RemoteTrack: Codable, Sendable, Hashable, Identifiable {
    public var id: String
    public var title: String
    public var artist: String
    public var albumID: String?
    public var duration: TimeInterval
    public var cover: String?
    public var isStarred: Bool
    public var isLive: Bool

    public init(
        id: String, title: String, artist: String, albumID: String? = nil, duration: TimeInterval = 0,
        cover: String? = nil, isStarred: Bool = false, isLive: Bool = false
    ) {
        self.id = id
        self.title = title
        self.artist = artist
        self.albumID = albumID
        self.duration = duration
        self.cover = cover
        self.isStarred = isStarred
        self.isLive = isLive
    }
}

public struct RemotePlayer: Codable, Sendable, Equatable {
    public enum Status: String, Codable, Sendable {
        case stopped
        case loading
        case playing
        case paused
    }

    public enum RepeatMode: String, Codable, Sendable, CaseIterable {
        case off
        case all
        case one

        public var next: RepeatMode {
            switch self {
            case .off: .all
            case .all: .one
            case .one: .off
            }
        }
    }

    public var track: RemoteTrack?
    public var entryID: Int?
    public var status: Status
    public var seconds: TimeInterval
    public var rate: Double
    public var volume: Double
    public var isShuffled: Bool
    public var repeatMode: RepeatMode
    public var canGoBack: Bool
    public var canSkip: Bool
    public var upcomingCount: Int

    public init(
        track: RemoteTrack? = nil, entryID: Int? = nil, status: Status = .stopped, seconds: TimeInterval = 0,
        rate: Double = 0, volume: Double = 1, isShuffled: Bool = false, repeatMode: RepeatMode = .off,
        canGoBack: Bool = false, canSkip: Bool = false, upcomingCount: Int = 0
    ) {
        self.track = track
        self.entryID = entryID
        self.status = status
        self.seconds = seconds
        self.rate = rate
        self.volume = volume
        self.isShuffled = isShuffled
        self.repeatMode = repeatMode
        self.canGoBack = canGoBack
        self.canSkip = canSkip
        self.upcomingCount = upcomingCount
    }

    public static let idle = RemotePlayer()

    public var isPlaying: Bool { status == .playing || status == .loading }
    public var isLive: Bool { track?.isLive == true }
}

public struct RemoteQueueEntry: Codable, Sendable, Hashable, Identifiable {
    public var id: Int
    public var track: RemoteTrack

    public init(id: Int, track: RemoteTrack) {
        self.id = id
        self.track = track
    }
}

public struct RemoteQueue: Codable, Sendable, Equatable {
    public var current: RemoteQueueEntry?
    public var upcoming: [RemoteQueueEntry]
    public var total: Int

    public init(current: RemoteQueueEntry? = nil, upcoming: [RemoteQueueEntry] = [], total: Int = 0) {
        self.current = current
        self.upcoming = upcoming
        self.total = total
    }

    public var hiddenCount: Int { max(0, total - upcoming.count) }

    public static let limit = 100
}

public struct RemoteHandoff: Codable, Sendable, Equatable {
    public var trackIDs: [String]
    public var index: Int
    public var seconds: TimeInterval

    public init(trackIDs: [String], index: Int, seconds: TimeInterval) {
        self.trackIDs = trackIDs
        self.index = index
        self.seconds = seconds
    }

    public init?(order trackIDs: [String], index: Int?, seconds: TimeInterval, limit: Int = RemoteHandoff.limit) {
        guard let index, trackIDs.indices.contains(index), limit > 0 else { return nil }
        let start = max(0, min(index - limit / 10, trackIDs.count - limit))
        let end = min(trackIDs.count, start + limit)
        self.init(trackIDs: Array(trackIDs[start..<end]), index: index - start, seconds: max(0, seconds))
    }

    public func keeping(_ isKnown: (String) -> Bool) -> RemoteHandoff? {
        guard trackIDs.indices.contains(index), isKnown(trackIDs[index]) else { return nil }
        var kept: [String] = []
        var current = 0
        for (offset, trackID) in trackIDs.enumerated() where isKnown(trackID) {
            if offset == index { current = kept.count }
            kept.append(trackID)
        }
        return RemoteHandoff(trackIDs: kept, index: current, seconds: seconds)
    }

    public static let limit = 2000
}

public enum RemoteCommand: Codable, Sendable, Equatable {
    case refresh
    case setPlaying(Bool)
    case next
    case previous
    case seek(seconds: TimeInterval)
    case setVolume(Double)
    case setShuffled(Bool)
    case setRepeatMode(RemotePlayer.RepeatMode)
    case setFavorite(trackID: String, isStarred: Bool)
    case jump(entryID: Int)
    case play(RemoteHandoff)
    case queue
    case handoff

    public var changesPlayback: Bool {
        switch self {
        case .refresh, .queue, .handoff: false
        default: true
        }
    }
}

public enum RemoteFailure: String, Codable, Sendable, Error {
    case notSignedIn
    case notFound
    case unreachable
}

public enum RemoteReply: Codable, Sendable, Equatable {
    case player(RemotePlayer)
    case queue(RemoteQueue)
    case handoff(RemoteHandoff)
    case failed(RemoteFailure)
}

public struct RemoteLevels: Codable, Sendable, Equatable {
    public var bands: [UInt8]

    public init(_ levels: [Float]) {
        bands = levels.map { UInt8((min(max($0, 0), 1) * 255).rounded()) }
    }

    public var values: [Float] { bands.map { Float($0) / 255 } }

    public static let interval: Duration = .milliseconds(50)
    public static let renewal: Duration = .seconds(2)
    public static let lease: Duration = .seconds(5)
}

public enum RemoteMessage: Codable, Sendable, Equatable {
    case player(RemotePlayer)
    case request(id: Int, command: RemoteCommand)
    case reply(id: Int, reply: RemoteReply)
    case followLevels
    case levels(RemoteLevels)
}
