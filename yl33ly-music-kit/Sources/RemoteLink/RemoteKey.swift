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
    public static func derive(account: String, secret: String) async -> RemoteKey {
        make(account: account, secret: secret, rounds: rounds)
    }

    static func make(account: String, secret: String, rounds: Int) -> RemoteKey {
        let salt = Data((saltPrefix + account.lowercased()).utf8)
        let master = SymmetricKey(data: stretched(password: Data(secret.utf8), salt: salt, rounds: rounds, length: secretLength))
        let shared = HKDF<SHA256>.deriveKey(inputKeyMaterial: master, info: Data(secretInfo.utf8), outputByteCount: secretLength)
        let tag = HKDF<SHA256>.deriveKey(inputKeyMaterial: master, info: Data(tagInfo.utf8), outputByteCount: tagLength)
        return RemoteKey(
            secret: shared.withUnsafeBytes { Data($0) },
            tag: tag.withUnsafeBytes { Data($0) }.map { String(format: "%02x", $0) }.joined()
        )
    }

    static func stretched(password: Data, salt: Data, rounds: Int, length: Int) -> Data {
        guard !password.isEmpty, !salt.isEmpty, rounds > 0, length > 0 else {
            return Data(SHA256.hash(data: salt + password))
        }
        let passwordBytes = password.map { CChar(bitPattern: $0) }
        let saltBytes = [UInt8](salt)
        var derived = [UInt8](repeating: 0, count: length)
        let status = CCKeyDerivationPBKDF(
            CCPBKDFAlgorithm(kCCPBKDF2), passwordBytes, passwordBytes.count, saltBytes, saltBytes.count,
            CCPseudoRandomAlgorithm(kCCPRFHmacAlgSHA256), UInt32(rounds), &derived, length
        )
        guard status == Int32(kCCSuccess) else {
            return Data(SHA256.hash(data: salt + password))
        }
        return Data(derived)
    }

    private static let rounds = 200_000
    private static let secretLength = 32
    private static let tagLength = 8
    private static let saltPrefix = "dev.yl33ly.Music.remote."
    private static let secretInfo = "secret"
    private static let tagInfo = "tag"
}
