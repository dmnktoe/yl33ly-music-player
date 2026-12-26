import Foundation
import RemoteLink
import Testing

@Suite("Remote wire format")
struct RemoteWireTests {
    static let track = RemoteTrack(
        id: "t1", title: "Song", artist: "Artist", albumID: "a1", duration: 215, cover: "c1", isStarred: true
    )

    static let player = RemotePlayer(
        track: track, entryID: 9, status: .playing, seconds: 12, rate: 1, volume: 0.6, isShuffled: true,
        repeatMode: .all, canGoBack: true, canSkip: true, upcomingCount: 4
    )

    static let handoff = RemoteHandoff(trackIDs: ["t1", "t2", "t3"], index: 1, seconds: 30)

    @Test("Every command survives encoding", arguments: [
        RemoteCommand.refresh, .setPlaying(true), .setPlaying(false), .next, .previous, .seek(seconds: 42.5),
        .setVolume(0.35), .setShuffled(true), .setRepeatMode(.one), .setFavorite(trackID: "t1", isStarred: true),
        .jump(entryID: 42), .play(RemoteWireTests.handoff), .queue, .handoff,
    ])
    func commandRoundTrip(command: RemoteCommand) throws {
        let message = RemoteMessage.request(id: 3, command: command)
        let data = try #require(RemoteWire.encode(message))
        #expect(RemoteWire.decode(RemoteMessage.self, from: data) == message)
    }

    @Test("Every reply survives encoding", arguments: [
        RemoteReply.player(RemoteWireTests.player), .player(.idle),
        .queue(RemoteQueue(
            current: RemoteQueueEntry(id: 1, track: RemoteWireTests.track),
            upcoming: [RemoteQueueEntry(id: 2, track: RemoteWireTests.track)], total: 12
        )),
        .handoff(RemoteWireTests.handoff), .failed(.notFound), .failed(.notSignedIn), .failed(.unreachable),
    ])
    func replyRoundTrip(reply: RemoteReply) throws {
        let message = RemoteMessage.reply(id: 8, reply: reply)
        let data = try #require(RemoteWire.encode(message))
        #expect(RemoteWire.decode(RemoteMessage.self, from: data) == message)
    }

    @Test("A pushed player state survives encoding")
    func playerRoundTrip() throws {
        let message = RemoteMessage.player(Self.player)
        let data = try #require(RemoteWire.encode(message))
        #expect(RemoteWire.decode(RemoteMessage.self, from: data) == message)
    }

    @Test("Levels survive encoding within one step of their scale")
    func levelsRoundTrip() throws {
        let levels = RemoteLevels([0, 0.25, 0.5, 1, 1.5, -1])
        for message in [RemoteMessage.levels(levels), .followLevels] {
            let data = try #require(RemoteWire.encode(message))
            #expect(RemoteWire.decode(RemoteMessage.self, from: data) == message)
        }
        for (value, expected) in zip(levels.values, [0, 0.25, 0.5, 1, 1, 0] as [Float]) {
            #expect(abs(value - expected) <= 1 / 255)
        }
    }

    @Test("A message from a newer version that can't be read yields nothing")
    func rejectsUnknownMessage() {
        #expect(RemoteWire.decode(RemoteMessage.self, from: Data(#"{"future":{}}"#.utf8)) == nil)
        #expect(RemoteWire.decode(RemoteMessage.self, from: Data([1, 2, 3])) == nil)
    }

    @Test("Frames come out whole however the bytes arrive")
    func framesAcrossChunks() throws {
        let first = Data("first".utf8)
        let second = Data(repeating: 7, count: 300)
        let stream = RemoteFramer.frame(first) + RemoteFramer.frame(second) + RemoteFramer.frame(Data())

        var whole = RemoteFramer()
        #expect(try whole.append(stream) == [first, second, Data()])

        var trickled = RemoteFramer()
        var received: [Data] = []
        for byte in stream {
            received += try trickled.append(Data([byte]))
        }
        #expect(received == [first, second, Data()])
    }

    @Test("A frame waits until its last byte has arrived")
    func holdsPartialFrame() throws {
        let frame = RemoteFramer.frame(Data("payload".utf8))
        var framer = RemoteFramer()
        #expect(try framer.append(frame.prefix(2)).isEmpty)
        #expect(try framer.append(frame.dropFirst(2).prefix(6)).isEmpty)
        #expect(try framer.append(frame.dropFirst(8)) == [Data("payload".utf8)])
    }

    @Test("A frame that claims to be larger than allowed is refused")
    func refusesOversizedFrame() {
        var framer = RemoteFramer()
        #expect(throws: RemoteFramer.Failure.oversized) {
            try framer.append(Data([0x7F, 0xFF, 0xFF, 0xFF]))
        }
    }
}
