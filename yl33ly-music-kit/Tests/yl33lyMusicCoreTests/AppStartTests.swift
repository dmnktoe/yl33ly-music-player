import Foundation
import NavidromeKit
import Synchronization
import Testing
@testable import yl33lyMusicCore

@Suite("App start")
@MainActor
struct AppStartTests {
    private final class FailingCredentialStore: CredentialStore {
        private let failure: CredentialStoreError
        private let reads = Mutex(0)

        init(failure: CredentialStoreError) {
            self.failure = failure
        }

        var readCount: Int { reads.withLock { $0 } }

        func password(for key: CredentialKey) throws -> String? {
            reads.withLock { $0 += 1 }
            throw failure
        }

        func setPassword(_ password: String, for key: CredentialKey) {}

        func removePassword(for key: CredentialKey) {}
    }

    private static func defaults(with account: Account) throws -> (UserDefaults, name: String) {
        let name = "AppStartTests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        let stored = AccountList(accounts: [account], active: account).encoded()
        defaults.set(stored.list, forKey: SettingsKey.accounts)
        defaults.set(stored.active, forKey: SettingsKey.activeAccount)
        return (defaults, name)
    }

    private let account = Account(baseURL: URL(string: "https://music.example.com") ?? URL(filePath: "/"), username: "anna")

    @Test("A locked keychain keeps the app waiting and the next start reads it again")
    func lockedKeychain() async throws {
        let store = FailingCredentialStore(failure: .locked)
        let (defaults, name) = try Self.defaults(with: account)
        defer { defaults.removePersistentDomain(forName: name) }
        let app = AppModel(credentials: store, defaults: defaults)

        await app.start()
        #expect(app.stage == .launching)
        #expect(app.pendingAccount == nil)
        #expect(app.session == nil)

        await app.start()
        #expect(store.readCount == 2)
        #expect(app.stage == .launching)
    }

    @Test("A keychain the user refused asks for the password once")
    func refusedKeychain() async throws {
        let store = FailingCredentialStore(failure: .accessDenied)
        let (defaults, name) = try Self.defaults(with: account)
        defer { defaults.removePersistentDomain(forName: name) }
        let app = AppModel(credentials: store, defaults: defaults)

        await app.start()
        await app.start()
        #expect(app.stage == .needsSetup)
        #expect(app.pendingAccount == account)
        #expect(store.readCount == 1)
    }
}
