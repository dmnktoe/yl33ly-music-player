import CommonCrypto
import CryptoKit
import Foundation

public struct RemoteKey: Sendable, Equatable {
    public let secret: Data
    public let tag: String

    public init(secret: Data, tag: String) {
        self.secret = secret
        self.tag = tag
    }

    @concurrent
    public static func derive(account: String, secret: String) async -> RemoteKey? {
        make(account: account, secret: secret, rounds: rounds)
    }

    static func make(account: String, secret: String, rounds: Int) -> RemoteKey? {
        let salt = Data((saltPrefix + account.lowercased()).utf8)
        guard let stretched = stretched(password: Data(secret.utf8), salt: salt, rounds: rounds, length: secretLength) else {
            return nil
        }
        let master = SymmetricKey(data: stretched)
        let shared = HKDF<SHA256>.deriveKey(inputKeyMaterial: master, info: Data(secretInfo.utf8), outputByteCount: secretLength)
        let tag = HKDF<SHA256>.deriveKey(inputKeyMaterial: master, info: Data(tagInfo.utf8), outputByteCount: tagLength)
        return RemoteKey(
            secret: shared.withUnsafeBytes { Data($0) },
            tag: tag.withUnsafeBytes { Data($0) }.map { String(format: "%02x", $0) }.joined()
        )
    }

    static func stretched(password: Data, salt: Data, rounds: Int, length: Int) -> Data? {
        guard !password.isEmpty, !salt.isEmpty, rounds > 0, length > 0 else { return nil }
        let passwordBytes = password.map { CChar(bitPattern: $0) }
        let saltBytes = [UInt8](salt)
        var derived = [UInt8](repeating: 0, count: length)
        let status = CCKeyDerivationPBKDF(
            CCPBKDFAlgorithm(kCCPBKDF2), passwordBytes, passwordBytes.count, saltBytes, saltBytes.count,
            CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), UInt32(rounds), &derived, length
        )
        return status == Int32(kCCSuccess) ? Data(derived) : nil
    }

    private static let rounds = 200_000
    private static let secretLength = 32
    private static let tagLength = 8
    private static let saltPrefix = "dev.yl33ly.Music.remote."
    private static let secretInfo = "secret"
    private static let tagInfo = "tag"
}
