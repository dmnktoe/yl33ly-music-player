import Foundation
import RemoteLink
import Testing

@Suite("Remote handoff")
struct RemoteHandoffTests {
    private static let order = (0..<50).map { "t\($0)" }

    @Test("A short queue moves whole")
    func keepsShortQueue() throws {
        let handoff = try #require(RemoteHandoff(order: Self.order, index: 7, seconds: 12))
        #expect(handoff.trackIDs == Self.order)
        #expect(handoff.index == 7)
        #expect(handoff.seconds == 12)
    }

    @Test("A long queue moves as a window that starts shortly before the current song")
    func windowsLongQueue() throws {
        let handoff = try #require(RemoteHandoff(order: Self.order, index: 30, seconds: 0, limit: 20))
        #expect(handoff.trackIDs.count == 20)
        #expect(handoff.trackIDs[handoff.index] == "t30")
        #expect(handoff.trackIDs.first == "t28")
    }

    @Test("Near the end the window still holds as many songs as allowed")
    func windowsAtEnd() throws {
        let handoff = try #require(RemoteHandoff(order: Self.order, index: 49, seconds: 0, limit: 20))
        #expect(handoff.trackIDs == Array(Self.order[30...]))
        #expect(handoff.trackIDs[handoff.index] == "t49")
    }

    @Test("Without a current song there is nothing to move")
    func needsCurrentSong() {
        #expect(RemoteHandoff(order: Self.order, index: nil, seconds: 0) == nil)
        #expect(RemoteHandoff(order: Self.order, index: 50, seconds: 0) == nil)
        #expect(RemoteHandoff(order: [], index: 0, seconds: 0) == nil)
    }

    @Test("Songs the other library doesn't have drop out and the current song keeps its place")
    func dropsUnknownSongs() throws {
        let handoff = RemoteHandoff(trackIDs: ["a", "b", "c", "d"], index: 2, seconds: 5)
        let kept = try #require(handoff.keeping { $0 != "a" && $0 != "d" })
        #expect(kept == RemoteHandoff(trackIDs: ["b", "c"], index: 1, seconds: 5))
    }

    @Test("A current song the other library doesn't have can't be moved")
    func needsKnownCurrentSong() {
        let handoff = RemoteHandoff(trackIDs: ["a", "b"], index: 1, seconds: 5)
        #expect(handoff.keeping { $0 != "b" } == nil)
        #expect(RemoteHandoff(trackIDs: ["a"], index: 4, seconds: 0).keeping { _ in true } == nil)
    }
}
