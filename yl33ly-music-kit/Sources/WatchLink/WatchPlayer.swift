import Foundation

public struct WatchPosition: Codable, Sendable, Equatable {
    public var seconds: TimeInterval
    public var date: Date
    public var rate: Double

    public init(seconds: TimeInterval, date: Date, rate: Double) {
        self.seconds = seconds
        self.date = date
        self.rate = rate
    }

    public static let zero = WatchPosition(seconds: 0, date: Date(timeIntervalSinceReferenceDate: 0), rate: 0)

    public func seconds(at date: Date, duration: TimeInterval) -> TimeInterval {
        let value = max(0, seconds + max(0, date.timeIntervalSince(self.date)) * rate)
        return duration > 0 ? min(value, duration) : value
    }
}

public struct WatchNowPlaying: Codable, Sendable, Equatable, Identifiable {
    public var id: String
    public var title: String
    public var subtitle: String
    public var albumID: String?
    public var duration: TimeInterval
    public var cover: String?
    public var isStarred: Bool
    public var isLive: Bool

    public init(
        id: String, title: String, subtitle: String, albumID: String? = nil, duration: TimeInterval = 0,
        cover: String? = nil, isStarred: Bool = false, isLive: Bool = false
    ) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.albumID = albumID
        self.duration = duration
        self.cover = cover
        self.isStarred = isStarred
        self.isLive = isLive
    }
}

extension WatchNowPlaying {
    public static let stationPrefix = "station-"

    public static func stationItemID(_ stationID: String) -> String {
        stationPrefix + stationID
    }
}

public struct WatchPlayer: Codable, Sendable, Equatable {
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

    public var item: WatchNowPlaying?
    public var status: Status
    public var position: WatchPosition
    public var isShuffled: Bool
    public var repeatMode: RepeatMode
    public var canGoBack: Bool
    public var canSkip: Bool
    public var upcomingCount: Int

    public init(
        item: WatchNowPlaying? = nil, status: Status = .stopped, position: WatchPosition = .zero,
        isShuffled: Bool = false, repeatMode: RepeatMode = .off, canGoBack: Bool = false, canSkip: Bool = false,
        upcomingCount: Int = 0
    ) {
        self.item = item
        self.status = status
        self.position = position
        self.isShuffled = isShuffled
        self.repeatMode = repeatMode
        self.canGoBack = canGoBack
        self.canSkip = canSkip
        self.upcomingCount = upcomingCount
    }

    public static let idle = WatchPlayer()

    public var isPlaying: Bool { status == .playing || status == .loading }

    public func seconds(at date: Date) -> TimeInterval {
        position.seconds(at: date, duration: item?.duration ?? 0)
    }

    public func progress(at date: Date) -> Double? {
        guard let item, !item.isLive, item.duration > 0 else { return nil }
        return min(max(seconds(at: date) / item.duration, 0), 1)
    }

    public func predicting(_ request: WatchRequest, at date: Date) -> WatchPlayer {
        var player = self
        switch request {
        case .togglePlayPause:
            guard item != nil else { return self }
            let seconds = seconds(at: date)
            player.status = isPlaying ? .paused : .playing
            player.position = WatchPosition(seconds: seconds, date: date, rate: isPlaying || item?.isLive == true ? 0 : 1)
        case .setFavorite(let trackID, let isStarred):
            guard item?.id == trackID else { return self }
            player.item?.isStarred = isStarred
        case .setShuffled(let isShuffled):
            player.isShuffled = isShuffled
        case .setRepeatMode(let mode):
            player.repeatMode = mode
        case .refresh, .next, .previous, .play, .playStation, .jump, .tracks, .queue, .cover:
            break
        }
        return player
    }
}
