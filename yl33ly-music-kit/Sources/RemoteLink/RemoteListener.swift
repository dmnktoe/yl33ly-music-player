import Foundation
import Network

public final class RemoteListener: @unchecked Sendable {
    public enum Event: Sendable {
        case ready
        case channel(RemoteChannel)
        case failed
    }

    public let events: AsyncStream<Event>

    private let listener: NWListener
    private let continuation: AsyncStream<Event>.Continuation
    private let queue = DispatchQueue(label: "dev.yl33ly.Music.remote.listener")

    public init(key: RemoteKey, advertises: Bool = true) throws {
        listener = try NWListener(using: RemoteService.parameters(key: key))
        if advertises {
            listener.service = NWListener.Service(type: RemoteService.type, txtRecord: RemoteService.record(for: key))
        }
        let stream = AsyncStream.makeStream(of: Event.self)
        events = stream.stream
        continuation = stream.continuation
    }

    deinit {
        listener.cancel()
    }

    public var port: UInt16? { listener.port?.rawValue }

    public func start() {
        let continuation = continuation
        listener.newConnectionHandler = { connection in
            continuation.yield(.channel(RemoteChannel(connection: connection)))
        }
        listener.stateUpdateHandler = { [weak self] state in
            switch state {
            case .ready:
                continuation.yield(.ready)
            case .failed:
                continuation.yield(.failed)
                continuation.finish()
                self?.listener.cancel()
            case .cancelled:
                continuation.finish()
            default:
                break
            }
        }
        listener.start(queue: queue)
    }

    public func cancel() {
        listener.cancel()
    }
}
