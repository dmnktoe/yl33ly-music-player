import Foundation
import NowPlayingShare

public struct WatchStamp: Codable, Sendable, Hashable, Comparable {
    public var epoch: Double
    public var serial: Int

    public init(epoch: Double, serial: Int) {
        self.epoch = epoch
        self.serial = serial
    }

    public static func < (first: WatchStamp, second: WatchStamp) -> Bool {
        (first.epoch, first.serial) < (second.epoch, second.serial)
    }
}

public struct WatchAccount: Codable, Sendable, Equatable {
    public var name: String

    public init(name: String) {
        self.name = name
    }
}

public struct WatchSnapshot: Codable, Sendable, Equatable {
    public var stamp: WatchStamp
    public var account: WatchAccount?
    public var player: WatchPlayer
    public var library: WatchLibrary

    public init(stamp: WatchStamp, account: WatchAccount?, player: WatchPlayer = .idle, library: WatchLibrary = .empty) {
        self.stamp = stamp
        self.account = account
        self.player = player
        self.library = library
    }

    public func replaces(_ shown: WatchSnapshot?) -> Bool {
        guard let shown else { return true }
        return stamp > shown.stamp
    }
}

public enum WatchRequest: Codable, Sendable, Equatable {
    case refresh
    case togglePlayPause
    case next
    case previous
    case setFavorite(trackID: String, isStarred: Bool)
    case setShuffled(Bool)
    case setRepeatMode(WatchPlayer.RepeatMode)
    case play(WatchCollection, startAt: Int?, shuffled: Bool)
    case playStation(String)
    case jump(entryID: Int)
    case tracks(WatchCollection)
    case queue
    case cover(id: String, pixels: Int)

    public var changesPlayback: Bool {
        switch self {
        case .refresh, .tracks, .queue, .cover: false
        default: true
        }
    }
}

public struct WatchCoverImage: Codable, Sendable, Equatable {
    public var jpeg: Data
    public var tint: WidgetTint?

    public init(jpeg: Data, tint: WidgetTint? = nil) {
        self.jpeg = jpeg
        self.tint = tint
    }
}

public enum WatchFailure: String, Codable, Sendable, Error {
    case notSignedIn
    case notFound
    case outdated
    case unreachable
}

public enum WatchReply: Codable, Sendable, Equatable {
    case snapshot(WatchSnapshot)
    case tracks(WatchTrackList)
    case queue(WatchQueue)
    case cover(WatchCoverImage)
    case failed(WatchFailure)
}

public enum WatchWire {
    public static let snapshotKey = "snapshot"

    public static let artworkPixels = 240
    public static let thumbnailPixels = 88
    public static let maximumCoverPixels = 320

    public static func encode(_ value: some Encodable) -> Data? {
        try? JSONEncoder().encode(value)
    }

    public static func decode<Value: Decodable>(_ type: Value.Type, from data: Data) -> Value? {
        try? JSONDecoder().decode(type, from: data)
    }

    public static func context(for snapshot: WatchSnapshot) -> [String: Any]? {
        encode(snapshot).map { [snapshotKey: $0] }
    }

    public static func snapshot(in context: [String: Any]) -> WatchSnapshot? {
        (context[snapshotKey] as? Data).flatMap { decode(WatchSnapshot.self, from: $0) }
    }
}
