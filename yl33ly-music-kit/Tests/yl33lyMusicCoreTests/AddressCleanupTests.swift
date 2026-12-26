import Foundation
import LibraryStore
import NavidromeKit
import Testing
@testable import yl33lyMusicCore

@Suite("Address cleanup")
@MainActor
struct AddressCleanupTests {
    private struct LockedStore: CredentialStore {
        func password(for key: CredentialKey) throws -> String? { throw CredentialStoreError.locked }
        func setPassword(_ password: String, for key: CredentialKey) throws {}
        func removePassword(for key: CredentialKey) throws {}
    }

    private let root = URL.temporaryDirectory.appending(path: "AddressCleanupTests-\(UUID().uuidString)")
    private let suite = "AddressCleanupTests.\(UUID().uuidString)"
    private let old = Account(baseURL: URL(string: "https://anna:secret@music.example.com")!, username: "anna")
    private let new = Account(baseURL: URL(string: "https://music.example.com")!, username: "anna")
    private let other = Account(baseURL: URL(string: "https://office.example.com")!, username: "anna")

    private func location(_ account: Account) -> LibraryLocation {
        LibraryLocation(
            configuration: ServerConfiguration(baseURL: account.baseURL, username: account.username, password: ""), root: root
        )
    }

    private func write(_ text: String, for account: Account) throws {
        let directory = location(account).supportDirectory
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try Data(text.utf8).write(to: directory.appending(path: "scrobbles.json"))
    }

    private func read(_ account: Account) -> String? {
        try? String(contentsOf: location(account).supportDirectory.appending(path: "scrobbles.json"), encoding: .utf8)
    }

    private func cleanUp(_ defaults: UserDefaults) {
        defaults.removePersistentDomain(forName: suite)
        try? FileManager.default.removeItem(at: root)
    }

    @Test("The password leaves the address; files, settings, name and keychain item move along")
    func moves() throws {
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { cleanUp(defaults) }
        let credentials = InMemoryCredentialStore()
        credentials.setPassword("secret", for: old.credentialKey)
        try write("plays", for: old)
        defaults.set("cover", forKey: "lastCover.\(location(old).serverID)")

        let cleanup = AddressCleanup(credentials: credentials, defaults: defaults, location: location)
        let list = cleanup.clean(AccountList(accounts: [other, old], active: old, names: [old: "Home"]))

        #expect(list == AccountList(accounts: [other, new], active: new, names: [new: "Home"]))
        #expect(read(new) == "plays")
        #expect(read(old) == nil)
        #expect(credentials.password(for: new.credentialKey) == "secret")
        #expect(credentials.password(for: old.credentialKey) == nil)
        #expect(defaults.string(forKey: "lastCover.\(location(new).serverID)") == "cover")
        #expect(defaults.object(forKey: "lastCover.\(location(old).serverID)") == nil)
    }

    @Test("A locked keychain leaves the account as it was")
    func locked() throws {
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { cleanUp(defaults) }
        try write("plays", for: old)
        let stored = AccountList(accounts: [old], active: old)
        let cleanup = AddressCleanup(credentials: LockedStore(), defaults: defaults, location: location)
        #expect(cleanup.clean(stored) == stored)
        #expect(read(old) == "plays")
    }

    @Test("An account that was added again keeps its own files")
    func existing() throws {
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { cleanUp(defaults) }
        try write("old", for: old)
        try write("new", for: new)
        let cleanup = AddressCleanup(credentials: InMemoryCredentialStore(), defaults: defaults, location: location)
        let list = cleanup.clean(AccountList(accounts: [old, new], active: old))
        #expect(list == AccountList(accounts: [new], active: new))
        #expect(read(new) == "new")
        #expect(read(old) == "old")
    }

    @Test("Addresses without a sign-in stay untouched")
    func untouched() throws {
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { cleanUp(defaults) }
        let stored = AccountList(accounts: [new, other], active: other)
        let cleanup = AddressCleanup(credentials: LockedStore(), defaults: defaults, location: location)
        #expect(cleanup.clean(stored) == stored)
    }
}
