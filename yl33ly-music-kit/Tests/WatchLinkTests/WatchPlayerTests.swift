import Foundation
import Testing
import WatchLink

@Suite("Watch player state")
struct WatchPlayerTests {
    private static let start = Date(timeIntervalSinceReferenceDate: 5_000)

    private static func player(
        status: WatchPlayer.Status = .playing, seconds: TimeInterval = 30, rate: Double = 1, duration: TimeInterval = 200,
        isLive: Bool = false
    ) -> WatchPlayer {
        WatchPlayer(
            item: WatchNowPlaying(id: "t1", title: "Song", subtitle: "Artist", duration: duration, isLive: isLive),
            status: status,
            position: WatchPosition(seconds: seconds, date: start, rate: rate)
        )
    }

    @Test("The position advances with the clock and stops at the end of the song")
    func positionAdvances() {
        let player = Self.player()
        #expect(player.seconds(at: Self.start) == 30)
        #expect(player.seconds(at: Self.start.addingTimeInterval(45)) == 75)
        #expect(player.seconds(at: Self.start.addingTimeInterval(900)) == 200)
        #expect(player.seconds(at: Self.start.addingTimeInterval(-10)) == 30)
    }

    @Test("A paused position stays where it is")
    func pausedPositionHolds() {
        let player = Self.player(status: .paused, rate: 0)
        #expect(player.seconds(at: Self.start.addingTimeInterval(600)) == 30)
    }

    @Test("Progress is a share of the duration and missing for streams and unknown lengths")
    func progress() {
        #expect(Self.player().progress(at: Self.start.addingTimeInterval(70)) == 0.5)
        #expect(Self.player().progress(at: Self.start.addingTimeInterval(900)) == 1)
        #expect(Self.player(duration: 0).progress(at: Self.start) == nil)
        #expect(Self.player(isLive: true).progress(at: Self.start) == nil)
        #expect(WatchPlayer.idle.progress(at: Self.start) == nil)
    }

    @Test("Pausing freezes the position at the moment of the tap")
    func predictsPause() {
        let tapped = Self.start.addingTimeInterval(20)
        let predicted = Self.player().predicting(.togglePlayPause, at: tapped)
        #expect(predicted.status == .paused)
        #expect(!predicted.isPlaying)
        #expect(predicted.seconds(at: tapped.addingTimeInterval(60)) == 50)
    }

    @Test("Resuming continues from the paused position")
    func predictsResume() {
        let tapped = Self.start.addingTimeInterval(300)
        let predicted = Self.player(status: .paused, rate: 0).predicting(.togglePlayPause, at: tapped)
        #expect(predicted.status == .playing)
        #expect(predicted.seconds(at: tapped.addingTimeInterval(10)) == 40)
    }

    @Test("A stream that resumes has no position to advance")
    func predictsLiveResume() {
        let predicted = Self.player(status: .paused, seconds: 0, rate: 0, duration: 0, isLive: true)
            .predicting(.togglePlayPause, at: Self.start)
        #expect(predicted.status == .playing)
        #expect(predicted.position.rate == 0)
    }

    @Test("Nothing is predicted while nothing is loaded")
    func idleStaysIdle() {
        #expect(WatchPlayer.idle.predicting(.togglePlayPause, at: Self.start) == .idle)
    }

    @Test("A favorite is predicted only for the song that is playing")
    func predictsFavorite() {
        let player = Self.player()
        #expect(player.predicting(.setFavorite(trackID: "t1", isStarred: true), at: Self.start).item?.isStarred == true)
        #expect(player.predicting(.setFavorite(trackID: "other", isStarred: true), at: Self.start) == player)
    }

    @Test("Shuffle and repeat are predicted as chosen")
    func predictsModes() {
        let player = Self.player()
        #expect(player.predicting(.setShuffled(true), at: Self.start).isShuffled)
        #expect(player.predicting(.setRepeatMode(.one), at: Self.start).repeatMode == .one)
    }

    @Test("Requests whose result only the iPhone knows leave the state alone", arguments: [
        WatchRequest.next, .previous, .refresh, .queue, .playStation("s1"), .jump(entryID: 3),
        .play(.album("a1"), startAt: nil, shuffled: false),
    ])
    func leavesStateAlone(request: WatchRequest) {
        let player = Self.player()
        #expect(player.predicting(request, at: Self.start.addingTimeInterval(5)) == player)
    }

    @Test("Repeat cycles through off, all and one")
    func repeatCycle() {
        #expect(WatchPlayer.RepeatMode.off.next == .all)
        #expect(WatchPlayer.RepeatMode.all.next == .one)
        #expect(WatchPlayer.RepeatMode.one.next == .off)
    }

    @Test("Loading counts as playing, so the button shows pause while a song starts")
    func loadingCountsAsPlaying() {
        #expect(Self.player(status: .loading).isPlaying)
        #expect(!Self.player(status: .stopped).isPlaying)
    }

    @Test("Station items carry a prefix that keeps them apart from songs")
    func stationIdentifiers() {
        #expect(WatchNowPlaying.stationItemID("s1") == WatchNowPlaying.stationPrefix + "s1")
    }
}
