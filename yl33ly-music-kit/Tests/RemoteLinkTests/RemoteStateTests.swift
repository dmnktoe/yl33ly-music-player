import Foundation
import RemoteLink
import Testing

@Suite("Remote player state")
struct RemoteStateTests {
    private static let start = Date(timeIntervalSinceReferenceDate: 5_000)

    private static func state(
        status: RemotePlayer.Status = .playing, seconds: TimeInterval = 30, rate: Double = 1, duration: TimeInterval = 200,
        isLive: Bool = false
    ) -> RemoteState {
        RemoteState(
            player: RemotePlayer(
                track: RemoteTrack(id: "t1", title: "Song", artist: "Artist", duration: duration, isLive: isLive),
                status: status, seconds: seconds, rate: rate, volume: 0.5
            ),
            date: start
        )
    }

    @Test("The position advances with the clock and stops at the end of the song")
    func positionAdvances() {
        let state = Self.state()
        #expect(state.seconds(at: Self.start) == 30)
        #expect(state.seconds(at: Self.start.addingTimeInterval(45)) == 75)
        #expect(state.seconds(at: Self.start.addingTimeInterval(900)) == 200)
        #expect(state.seconds(at: Self.start.addingTimeInterval(-10)) == 30)
    }

    @Test("A paused position stays where it is")
    func pausedPositionHolds() {
        #expect(Self.state(status: .paused, rate: 0).seconds(at: Self.start.addingTimeInterval(600)) == 30)
    }

    @Test("Progress is a share of the duration and missing for streams and unknown lengths")
    func progress() {
        #expect(Self.state().progress(at: Self.start.addingTimeInterval(70)) == 0.5)
        #expect(Self.state(duration: 0).progress(at: Self.start) == nil)
        #expect(Self.state(isLive: true).progress(at: Self.start) == nil)
        #expect(RemoteState.idle.progress(at: Self.start) == nil)
    }

    @Test("The player that goes on the wire carries the position of that moment")
    func playerAtSendTime() {
        let sent = Self.state().player(at: Self.start.addingTimeInterval(20))
        #expect(sent.seconds == 50)
        #expect(sent.rate == 1)
    }

    @Test("Pausing freezes the position at the moment of the tap")
    func predictsPause() {
        let tapped = Self.start.addingTimeInterval(20)
        let predicted = Self.state().predicting(.setPlaying(false), at: tapped)
        #expect(predicted.player.status == .paused)
        #expect(predicted.seconds(at: tapped.addingTimeInterval(60)) == 50)
    }

    @Test("Resuming continues from the paused position")
    func predictsResume() {
        let tapped = Self.start.addingTimeInterval(300)
        let predicted = Self.state(status: .paused, rate: 0).predicting(.setPlaying(true), at: tapped)
        #expect(predicted.player.status == .playing)
        #expect(predicted.seconds(at: tapped.addingTimeInterval(10)) == 40)
    }

    @Test("Asking for the state the player is already in changes nothing")
    func ignoresRepeatedPlay() {
        let state = Self.state()
        #expect(state.predicting(.setPlaying(true), at: Self.start.addingTimeInterval(20)) == state)
        #expect(RemoteState.idle.predicting(.setPlaying(true), at: Self.start) == .idle)
    }

    @Test("A stream that resumes doesn't start counting")
    func liveStreamHasNoRate() {
        let predicted = Self.state(status: .paused, rate: 0, duration: 0, isLive: true)
            .predicting(.setPlaying(true), at: Self.start)
        #expect(predicted.player.status == .playing)
        #expect(predicted.player.rate == 0)
    }

    @Test("Seeking moves the position at once and stays inside the song")
    func predictsSeek() {
        let tapped = Self.start.addingTimeInterval(5)
        #expect(Self.state().predicting(.seek(seconds: 120), at: tapped).seconds(at: tapped.addingTimeInterval(10)) == 130)
        #expect(Self.state().predicting(.seek(seconds: 999), at: tapped).seconds(at: tapped) == 200)
        #expect(Self.state().predicting(.seek(seconds: -4), at: tapped).seconds(at: tapped) == 0)
        let live = Self.state(isLive: true)
        #expect(live.predicting(.seek(seconds: 10), at: tapped) == live)
    }

    @Test("Volume, shuffle and repeat show at once")
    func predictsSettings() {
        let state = Self.state()
        #expect(state.predicting(.setVolume(0.9), at: Self.start).player.volume == 0.9)
        #expect(state.predicting(.setVolume(4), at: Self.start).player.volume == 1)
        #expect(state.predicting(.setShuffled(true), at: Self.start).player.isShuffled)
        #expect(state.predicting(.setRepeatMode(.one), at: Self.start).player.repeatMode == .one)
    }

    @Test("A favorite shows at once, but only on the song it belongs to")
    func predictsFavorite() {
        let state = Self.state()
        #expect(state.predicting(.setFavorite(trackID: "t1", isStarred: true), at: Self.start).player.track?.isStarred == true)
        #expect(state.predicting(.setFavorite(trackID: "other", isStarred: true), at: Self.start) == state)
    }

    @Test("Requests whose result only the Mac knows leave the state alone", arguments: [
        RemoteCommand.refresh, .next, .previous, .jump(entryID: 3), .queue, .handoff,
        .play(RemoteHandoff(trackIDs: ["t2"], index: 0, seconds: 0)),
    ])
    func leavesStateAlone(command: RemoteCommand) {
        let state = Self.state()
        #expect(state.predicting(command, at: Self.start.addingTimeInterval(9)) == state)
    }

    @Test("Repeat cycles off, all, one")
    func repeatCycle() {
        #expect(RemotePlayer.RepeatMode.off.next == .all)
        #expect(RemotePlayer.RepeatMode.all.next == .one)
        #expect(RemotePlayer.RepeatMode.one.next == .off)
    }
}
