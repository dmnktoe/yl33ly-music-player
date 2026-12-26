import Testing
@testable import yl33lyMusicCore

@Suite("Interruptions by calls and other apps")
struct PlaybackInterruptionTests {
    @Test("Music that a call interrupts goes on afterwards, once")
    func resumes() {
        var interruption = PlaybackInterruption()
        interruption.begin(isPlaying: true)
        interruption.begin(isPlaying: false)
        let first = interruption.end(shouldResume: true, isPaused: true)
        #expect(first)
        let second = interruption.end(shouldResume: true, isPaused: true)
        #expect(!second)
    }

    @Test("Music that was paused by hand stays paused after a later call")
    func staysPaused() {
        var interruption = PlaybackInterruption()
        interruption.begin(isPlaying: true)
        interruption.forget()
        interruption.begin(isPlaying: false)
        let resumes = interruption.end(shouldResume: true, isPaused: true)
        #expect(!resumes)
    }

    @Test("A stopped player doesn't start, nor does one the system advises against")
    func staysSilent() {
        var interruption = PlaybackInterruption()
        interruption.begin(isPlaying: true)
        let stopped = interruption.end(shouldResume: true, isPaused: false)
        #expect(!stopped)
        interruption.begin(isPlaying: true)
        let discouraged = interruption.end(shouldResume: false, isPaused: true)
        #expect(!discouraged)
        let later = interruption.end(shouldResume: true, isPaused: true)
        #expect(!later)
    }
}
