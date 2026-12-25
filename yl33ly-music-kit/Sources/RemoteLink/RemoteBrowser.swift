import Foundation
import Network

public final class RemoteBrowser: @unchecked Sendable {
    public struct Host: Sendable, Hashable, Identifiable {
        public var name: String
        public var domain: String
        public var tag: String
        public var version: Int

        public init(name: String, domain: String, tag: String, version: Int) {
            self.name = name
            self.domain = domain
            self.tag = tag
            self.version = version
        }

        public var id: String { name + "\n" + domain }

        public func matches(_ key: RemoteKey) -> Bool {
            tag == key.tag && version == RemoteWire.version
        }

        var endpoint: NWEndpoint {
            .service(name: name, type: RemoteService.type, domain: domain, interface: nil)
        }
    }

    public let hosts: AsyncStream<[Host]>

    private let browser: NWBrowser
    private let continuation: AsyncStream<[Host]>.Continuation
    private let queue = DispatchQueue(label: "dev.yl33ly.Music.remote.browser")

    public init() {
        browser = NWBrowser(for: .bonjourWithTXTRecord(type: RemoteService.type, domain: nil), using: NWParameters())
        let stream = AsyncStream.makeStream(of: [Host].self, bufferingPolicy: .bufferingNewest(1))
        hosts = stream.stream
        continuation = stream.continuation
    }

    deinit {
        browser.cancel()
    }

    public func start() {
        let continuation = continuation
        browser.browseResultsChangedHandler = { results, _ in
            continuation.yield(results.compactMap(Self.host).sorted { $0.id < $1.id })
        }
        browser.stateUpdateHandler = { [weak self] state in
            switch state {
            case .failed:
                continuation.finish()
                self?.browser.cancel()
            case .cancelled:
                continuation.finish()
            default:
                break
            }
        }
        browser.start(queue: queue)
    }

    public func cancel() {
        browser.cancel()
    }

    private static func host(_ result: NWBrowser.Result) -> Host? {
        guard case .service(let name, _, let domain, _) = result.endpoint,
              case .bonjour(let record) = result.metadata,
              let tag = record[RemoteService.tagKey],
              let version = record[RemoteService.versionKey].flatMap(Int.init) else { return nil }
        return Host(name: name, domain: domain, tag: tag, version: version)
    }
}
