import Foundation
@testable import RemoteLink
import Testing

@Suite("Remote key")
struct RemoteKeyTests {
    private static func hex(_ data: Data) -> String {
        data.map { String(format: "%02x", $0) }.joined()
    }

    @Test("The password is stretched with PBKDF2-HMAC-SHA256")
    func stretchesWithStandardFunction() throws {
        let derived = try #require(RemoteKey.stretched(password: Data("password".utf8), salt: Data("salt".utf8), rounds: 1, length: 32))
        #expect(Self.hex(derived) == "120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b")
    }

    @Test("The same account yields the same key on every device")
    func isDeterministic() throws {
        let first = try #require(RemoteKey.make(account: "Listener", secret: "correct horse", rounds: 10))
        let second = try #require(RemoteKey.make(account: "listener", secret: "correct horse", rounds: 10))
        #expect(first == second)
        #expect(first.secret.count == 32)
        #expect(first.tag.count == 16)
    }

    @Test("Another password or another user yields another key and another tag")
    func differsByAccount() throws {
        let key = try #require(RemoteKey.make(account: "listener", secret: "correct horse", rounds: 10))
        let otherPassword = try #require(RemoteKey.make(account: "listener", secret: "battery staple", rounds: 10))
        let otherUser = try #require(RemoteKey.make(account: "guest", secret: "correct horse", rounds: 10))
        #expect(key.secret != otherPassword.secret)
        #expect(key.tag != otherPassword.tag)
        #expect(key.secret != otherUser.secret)
        #expect(key.tag != otherUser.tag)
    }

    @Test("Without a password there is no key")
    func needsPassword() {
        #expect(RemoteKey.make(account: "listener", secret: "", rounds: 10) == nil)
    }

    @Test("The advertised tag doesn't contain the secret")
    func tagIsSeparate() throws {
        let key = try #require(RemoteKey.make(account: "listener", secret: "correct horse", rounds: 10))
        #expect(!Self.hex(key.secret).contains(key.tag))
    }

    @Test("A host is only a match with the same tag and the same protocol version")
    func hostMatching() throws {
        let key = try #require(RemoteKey.make(account: "listener", secret: "correct horse", rounds: 10))
        let host = RemoteBrowser.Host(name: "Mac", domain: "local.", tag: key.tag, version: RemoteWire.version)
        #expect(host.matches(key))
        #expect(!RemoteBrowser.Host(name: "Mac", domain: "local.", tag: "0000000000000000", version: RemoteWire.version).matches(key))
        #expect(!RemoteBrowser.Host(name: "Mac", domain: "local.", tag: key.tag, version: RemoteWire.version + 1).matches(key))
    }
}
