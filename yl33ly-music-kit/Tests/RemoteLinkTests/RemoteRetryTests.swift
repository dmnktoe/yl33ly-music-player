@testable import RemoteLink
import Testing

@Suite("Reconnecting to a Mac")
struct RemoteRetryTests {
    @Test("A few quick attempts, then a slow one that never gives up")
    func delays() {
        var retry = RemoteRetry()
        let quick = (0..<RemoteRetry.quickLimit).map { _ in retry.delayAfterFailure() }
        #expect(quick == [.seconds(2), .seconds(4), .seconds(6), .seconds(8)])
        #expect(!retry.isPersistent)

        let slow = (0..<100).map { _ in retry.delayAfterFailure() }
        #expect(slow.allSatisfy { $0 == .seconds(30) })
        #expect(retry.isPersistent)
    }
}
