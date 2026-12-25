import Foundation
import NavidromeKit

public nonisolated struct RemoteIdentity: Equatable, Sendable {
    public var account: String
    public var secret: String

    public init(account: String, secret: String) {
        self.account = account
        self.secret = secret
    }
}

extension AppModel.Session {
    public var remoteIdentity: RemoteIdentity {
        switch client.configuration.credentials {
        case .password(let username, let password): RemoteIdentity(account: username, secret: password)
        case .apiKey(let key): RemoteIdentity(account: account.username, secret: key)
        }
    }
}
