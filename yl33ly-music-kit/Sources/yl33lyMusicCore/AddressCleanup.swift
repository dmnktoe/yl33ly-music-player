import Foundation
import LibraryStore
import NavidromeKit
import OSLog

struct AddressCleanup {
    private static let log = Logger(subsystem: AppProfile.bundleID, category: "Accounts")

    let credentials: any CredentialStore
    let defaults: UserDefaults
    var location: (Account) -> LibraryLocation = { $0.location }

    func clean(_ stored: AccountList) -> AccountList {
        var list = stored
        for account in stored.accounts {
            guard let cleaned = Self.cleaned(account), move(account, to: cleaned) else { continue }
            list.replace(account, with: cleaned)
        }
        return list
    }

    private static func cleaned(_ account: Account) -> Account? {
        guard account.baseURL.user() != nil || account.baseURL.password() != nil else { return nil }
        guard let url = ServerConfiguration.normalizedBaseURL(from: account.baseURL.absoluteString) else { return nil }
        return Account(baseURL: url, username: account.username)
    }

    private func move(_ account: Account, to cleaned: Account) -> Bool {
        let old = location(account)
        let new = location(cleaned)
        do {
            if try credentials.password(for: cleaned.credentialKey) == nil,
               let password = try credentials.password(for: account.credentialKey) {
                try credentials.setPassword(password, for: cleaned.credentialKey)
            }
            try move(old.supportDirectory, to: new.supportDirectory)
        } catch {
            Self.log.error("A stored address couldn't be cleaned: \(String(describing: error), privacy: .private)")
            return false
        }
        try? move(old.cachesDirectory, to: new.cachesDirectory)
        moveSettings(from: old.serverID, to: new.serverID)
        try? credentials.removePassword(for: account.credentialKey)
        Self.log.info("Removed a sign-in from a stored address")
        return true
    }

    private func move(_ source: URL, to target: URL) throws {
        let files = FileManager.default
        guard files.fileExists(atPath: source.path), !files.fileExists(atPath: target.path) else { return }
        try files.moveItem(at: source, to: target)
    }

    private func moveSettings(from old: String, to new: String) {
        for (key, value) in defaults.dictionaryRepresentation() where key.hasSuffix(".\(old)") {
            let target = key.dropLast(old.count) + new
            if defaults.object(forKey: String(target)) == nil { defaults.set(value, forKey: String(target)) }
            defaults.removeObject(forKey: key)
        }
    }
}
