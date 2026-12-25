#if os(iOS)
import Foundation
import WatchConnectivity

nonisolated final class WatchSessionReceiver: NSObject, WCSessionDelegate, @unchecked Sendable {
    private let onChange: @MainActor @Sendable () -> Void
    private let onRequest: @MainActor @Sendable (Data) async -> Data

    private nonisolated struct Reply: @unchecked Sendable {
        let send: (Data) -> Void
    }

    init(
        onChange: @escaping @MainActor @Sendable () -> Void,
        onRequest: @escaping @MainActor @Sendable (Data) async -> Data
    ) {
        self.onChange = onChange
        self.onRequest = onRequest
        super.init()
    }

    func session(
        _ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: (any Error)?
    ) {
        notify()
    }

    func sessionDidBecomeInactive(_ session: WCSession) {}

    func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    func sessionWatchStateDidChange(_ session: WCSession) {
        notify()
    }

    func sessionReachabilityDidChange(_ session: WCSession) {
        notify()
    }

    func session(_ session: WCSession, didReceiveMessageData messageData: Data, replyHandler: @escaping (Data) -> Void) {
        let onRequest = onRequest
        let reply = Reply(send: replyHandler)
        Task { @MainActor in
            reply.send(await onRequest(messageData))
        }
    }

    private func notify() {
        let onChange = onChange
        Task { @MainActor in onChange() }
    }
}
#endif
