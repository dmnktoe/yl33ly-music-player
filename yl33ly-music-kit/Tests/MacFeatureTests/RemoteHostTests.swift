#if os(macOS)
import Foundation
@testable import MacFeature
import Network
@testable import RemoteLink
import Testing

@Suite("Remote host", .timeLimit(.minutes(1)))
@MainActor
struct RemoteHostTests {
    private static let key = RemoteKey.make(account: "listener", secret: "correct horse", rounds: 1)!

    private let host = RemoteHost()

    private func serve() async throws -> RemoteListener {
        let listener = try RemoteListener(key: Self.key, advertises: false)
        let (ready, signal) = AsyncStream.makeStream(of: Void.self)
        Task { [host] in
            for await event in listener.events {
                switch event {
                case .ready: signal.finish()
                case .channel(let channel): host.accept(channel)
                case .failed: signal.finish()
                }
            }
        }
        listener.start()
        for await _ in ready {}
        return listener
    }

    private func connection(to listener: RemoteListener, key: RemoteKey = key) throws -> NWConnection {
        let port = try #require(listener.port.flatMap(NWEndpoint.Port.init(rawValue:)))
        return NWConnection(host: "127.0.0.1", port: port, using: RemoteService.parameters(key: key))
    }

    private func waitForGreeting(_ client: RemoteChannel) async {
        for await event in client.events {
            if case .message(.player) = event { return }
        }
        Issue.record("The host never sent its player")
    }

    private func waitForController(_ isPresent: Bool) async throws {
        while host.hasController != isPresent {
            try await Task.sleep(for: .milliseconds(10))
        }
    }

    @Test("A controller counts from the handshake until the last one has left")
    func followsControllers() async throws {
        let listener = try await serve()
        #expect(!host.hasController)

        let first = RemoteChannel(connection: try connection(to: listener))
        first.start()
        await waitForGreeting(first)
        let second = RemoteChannel(connection: try connection(to: listener))
        second.start()
        await waitForGreeting(second)
        #expect(host.hasController)

        first.close()
        try await Task.sleep(for: .milliseconds(300))
        #expect(host.hasController)

        second.close()
        try await waitForController(false)
        listener.cancel()
    }

    @Test("A connection that breaks off no longer counts")
    func noticesAbortedConnection() async throws {
        let listener = try await serve()
        let connection = try connection(to: listener)
        connection.start(queue: .global())
        try await waitForController(true)

        connection.forceCancel()
        try await waitForController(false)
        listener.cancel()
    }

    @Test("Connections that never finish the handshake leave room for a controller")
    func keepsRoomForController() async throws {
        let listener = try await serve()
        let port = try #require(listener.port.flatMap(NWEndpoint.Port.init(rawValue:)))
        let silent = (0..<12).map { _ in NWConnection(host: "127.0.0.1", port: port, using: .tcp) }
        for connection in silent { connection.start(queue: .global()) }
        try await Task.sleep(for: .milliseconds(300))

        let client = RemoteChannel(connection: try connection(to: listener))
        client.start()
        await waitForGreeting(client)
        #expect(host.hasController)

        for connection in silent { connection.forceCancel() }
        client.close()
        listener.cancel()
    }

    @Test("A device with another account's key never counts")
    func ignoresForeignKey() async throws {
        let listener = try await serve()
        let foreign = try #require(RemoteKey.make(account: "listener", secret: "battery staple", rounds: 1))
        let client = RemoteChannel(connection: try connection(to: listener, key: foreign))
        client.start()
        for await event in client.events {
            #expect(event == .closed)
        }
        try await Task.sleep(for: .milliseconds(300))
        #expect(!host.hasController)
        listener.cancel()
    }
}
#endif
