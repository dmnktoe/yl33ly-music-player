import Foundation
import Network
@testable import RemoteLink
import Testing

@Suite("Remote channel")
struct RemoteChannelTests {
    private static let key = RemoteKey.make(account: "listener", secret: "correct horse", rounds: 1)!

    private static func client(port: UInt16, key: RemoteKey) throws -> RemoteChannel {
        let port = try #require(NWEndpoint.Port(rawValue: port))
        return RemoteChannel(connection: NWConnection(host: "127.0.0.1", port: port, using: RemoteService.parameters(key: key)))
    }

    private static func listener() throws -> RemoteListener {
        try RemoteListener(key: key, advertises: false)
    }

    @Test("Messages cross the encrypted connection in both directions", .timeLimit(.minutes(1)))
    func exchangesMessages() async throws {
        let listener = try Self.listener()
        var listenerEvents = listener.events.makeAsyncIterator()
        listener.start()
        guard case .ready = await listenerEvents.next() else {
            Issue.record("The listener didn't start")
            return
        }
        let client = try Self.client(port: try #require(listener.port), key: Self.key)
        var clientEvents = client.events.makeAsyncIterator()
        client.start()

        guard case .channel(let server) = await listenerEvents.next() else {
            Issue.record("The listener didn't hand over the connection")
            return
        }
        var serverEvents = server.events.makeAsyncIterator()
        server.start()

        let clientReady = await clientEvents.next()
        let serverReady = await serverEvents.next()
        #expect(clientReady == .ready)
        #expect(serverReady == .ready)

        let request = RemoteMessage.request(id: 7, command: .seek(seconds: 42))
        client.send(request)
        let received = await serverEvents.next()
        #expect(received == .message(request))

        let reply = RemoteMessage.reply(id: 7, reply: .player(RemotePlayer(status: .playing, seconds: 42, rate: 1)))
        server.send(reply)
        server.send(.player(.idle))
        let answered = await clientEvents.next()
        let pushed = await clientEvents.next()
        #expect(answered == .message(reply))
        #expect(pushed == .message(.player(.idle)))

        client.close()
        let ended = await serverEvents.next()
        #expect(ended == .closed)
        listener.cancel()
    }

    @Test("A device with another account's key never gets a connection", .timeLimit(.minutes(1)))
    func refusesForeignKey() async throws {
        let listener = try Self.listener()
        var listenerEvents = listener.events.makeAsyncIterator()
        listener.start()
        guard case .ready = await listenerEvents.next() else {
            Issue.record("The listener didn't start")
            return
        }
        let foreign = try #require(RemoteKey.make(account: "listener", secret: "battery staple", rounds: 1))
        let client = try Self.client(port: try #require(listener.port), key: foreign)
        var clientEvents = client.events.makeAsyncIterator()
        client.start()

        guard case .channel(let server) = await listenerEvents.next() else {
            Issue.record("The listener didn't hand over the connection")
            return
        }
        var serverEvents = server.events.makeAsyncIterator()
        server.start()

        let clientEnd = await clientEvents.next()
        let serverEnd = await serverEvents.next()
        #expect(clientEnd == .closed)
        #expect(serverEnd == .closed)
        listener.cancel()
    }
}
