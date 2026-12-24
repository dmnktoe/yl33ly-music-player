#if os(watchOS)
import Foundation
import WatchConnectivity
import WatchLink

nonisolated final class WatchSessionLink: NSObject, WCSessionDelegate, @unchecked Sendable {
    private var onSnapshot: (@MainActor @Sendable (WatchSnapshot) -> Void)?
    private var onReachability: (@MainActor @Sendable (Bool) -> Void)?

    func activate(
        onSnapshot: @escaping @MainActor @Sendable (WatchSnapshot) -> Void,
        onReachability: @escaping @MainActor @Sendable (Bool) -> Void
    ) {
        guard WCSession.isSupported(), self.onSnapshot == nil else { return }
        self.onSnapshot = onSnapshot
        self.onReachability = onReachability
        let session = WCSession.default
        session.delegate = self
        session.activate()
    }

    // MARK: - Requests

    @concurrent
    func send(_ request: WatchRequest) async -> WatchReply {
        guard let data = WatchWire.encode(request) else { return .failed(.outdated) }
        guard await Self.waitUntilReachable() else { return .failed(.unreachable) }
        let reply: Data? = await withCheckedContinuation { continuation in
            WCSession.default.sendMessageData(
                data,
                replyHandler: { continuation.resume(returning: $0) },
                errorHandler: { _ in continuation.resume(returning: nil) }
            )
        }
        guard let reply else { return .failed(.unreachable) }
        return WatchWire.decode(WatchReply.self, from: reply) ?? .failed(.outdated)
    }

    @concurrent
    private static func waitUntilReachable() async -> Bool {
        for _ in 0..<attempts {
            if isReachable { return true }
            guard !Task.isCancelled else { return false }
            try? await Task.sleep(for: interval)
        }
        return isReachable
    }

    @concurrent
    func drain() async {
        for _ in 0..<Self.attempts {
            let session = WCSession.default
            if session.activationState == .activated, !session.hasContentPending { break }
            try? await Task.sleep(for: Self.interval)
        }
        try? await Task.sleep(for: Self.interval)
    }

    private static var isReachable: Bool {
        let session = WCSession.default
        return session.activationState == .activated && session.isReachable
    }

    // MARK: - Delegate

    func session(
        _ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: (any Error)?
    ) {
        deliver(WatchWire.snapshot(in: session.receivedApplicationContext))
        report(session.isReachable)
    }

    func sessionReachabilityDidChange(_ session: WCSession) {
        report(session.isReachable)
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        deliver(WatchWire.snapshot(in: applicationContext))
    }

    func session(_ session: WCSession, didReceiveMessageData messageData: Data) {
        deliver(WatchWire.decode(WatchSnapshot.self, from: messageData))
    }

    private func deliver(_ snapshot: WatchSnapshot?) {
        guard let snapshot, let onSnapshot else { return }
        Task { @MainActor in onSnapshot(snapshot) }
    }

    private func report(_ isReachable: Bool) {
        guard let onReachability else { return }
        Task { @MainActor in onReachability(isReachable) }
    }

    private static let attempts = 20
    private static let interval: Duration = .milliseconds(100)
}
#endif
