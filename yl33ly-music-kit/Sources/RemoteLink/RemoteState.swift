import Foundation

public struct RemoteState: Sendable, Equatable {
    public var player: RemotePlayer
    public var date: Date

    public init(player: RemotePlayer, date: Date) {
        self.player = player
        self.date = date
    }

    public static let idle = RemoteState(player: .idle, date: Date(timeIntervalSinceReferenceDate: 0))

    public var duration: TimeInterval { player.track?.duration ?? 0 }

    public func seconds(at date: Date) -> TimeInterval {
        let value = max(0, player.seconds + max(0, date.timeIntervalSince(self.date)) * player.rate)
        return duration > 0 ? min(value, duration) : value
    }

    public func progress(at date: Date) -> Double? {
        guard !player.isLive, duration > 0 else { return nil }
        return min(max(seconds(at: date) / duration, 0), 1)
    }

    public func player(at date: Date) -> RemotePlayer {
        var player = player
        player.seconds = seconds(at: date)
        return player
    }

    public func predicting(_ command: RemoteCommand, at date: Date) -> RemoteState {
        var state = self
        switch command {
        case .setPlaying(let isPlaying):
            guard player.track != nil, isPlaying != player.isPlaying else { return self }
            state.player.seconds = seconds(at: date)
            state.player.status = isPlaying ? .playing : .paused
            state.player.rate = isPlaying && !player.isLive ? 1 : 0
            state.date = date
        case .seek(let seconds):
            guard player.track != nil, !player.isLive else { return self }
            state.player.seconds = duration > 0 ? min(max(seconds, 0), duration) : max(seconds, 0)
            state.date = date
        case .setVolume(let volume):
            state.player.volume = min(max(volume, 0), 1)
        case .setShuffled(let isShuffled):
            state.player.isShuffled = isShuffled
        case .setRepeatMode(let mode):
            state.player.repeatMode = mode
        case .setFavorite(let trackID, let isStarred):
            guard player.track?.id == trackID else { return self }
            state.player.track?.isStarred = isStarred
        case .refresh, .next, .previous, .jump, .play, .queue, .handoff:
            break
        }
        return state
    }
}
