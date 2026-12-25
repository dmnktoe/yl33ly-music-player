import Foundation
import Network

public final class RemoteChannel: @unchecked Sendable {
    public enum Event: Sendable, Equatable {
        case ready
        case message(RemoteMessage)
        case closed
    }

    public let events: AsyncStream<Event>

    private let connection: NWConnection
    private let continuation: AsyncStream<Event>.Continuation
    private let queue = DispatchQueue(label: "dev.yl33ly.Music.remote.channel")
    private var framer = RemoteFramer()

    init(connection: NWConnection) {
        self.connection = connection
        let stream = AsyncStream.makeStream(of: Event.self)
        events = stream.stream
        continuation = stream.continuation
    }

    public convenience init(host: RemoteBrowser.Host, key: RemoteKey) {
        self.init(connection: NWConnection(to: host.endpoint, using: RemoteService.parameters(key: key)))
    }

    deinit {
        connection.cancel()
    }

    public func start() {
        connection.stateUpdateHandler = { [weak self] state in
            self?.handle(state)
        }
        connection.start(queue: queue)
    }

    public func send(_ message: RemoteMessage) {
        guard let payload = RemoteWire.encode(message) else { return }
        connection.send(content: RemoteFramer.frame(payload), completion: .contentProcessed { [weak self] error in
            if error != nil { self?.close() }
        })
    }

    public func close() {
        connection.cancel()
    }

    private func handle(_ state: NWConnection.State) {
        switch state {
        case .ready:
            continuation.yield(.ready)
            receive()
        case .waiting, .failed:
            finish()
            connection.cancel()
        case .cancelled:
            finish()
        default:
            break
        }
    }

    private func finish() {
        continuation.yield(.closed)
        continuation.finish()
    }

    private func receive() {
        connection.receive(minimumIncompleteLength: 1, maximumLength: Self.chunk) { [weak self] data, _, isComplete, error in
            guard let self else { return }
            if let data, !data.isEmpty, !self.accept(data) {
                self.close()
                return
            }
            if isComplete || error != nil {
                self.close()
                return
            }
            self.receive()
        }
    }

    private func accept(_ data: Data) -> Bool {
        guard let payloads = try? framer.append(data) else { return false }
        for payload in payloads {
            guard let message = RemoteWire.decode(RemoteMessage.self, from: payload) else { continue }
            continuation.yield(.message(message))
        }
        return true
    }

    private static let chunk = 64 * 1024
}
