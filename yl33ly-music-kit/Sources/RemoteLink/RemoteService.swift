import Foundation
import Network
import Security

public enum RemoteService {
    public static let type = "_yl33ly-remote._tcp"

    static let tagKey = "tag"
    static let versionKey = "v"

    static func record(for key: RemoteKey) -> NWTXTRecord {
        NWTXTRecord([tagKey: key.tag, versionKey: String(RemoteWire.version)])
    }

    static func parameters(key: RemoteKey) -> NWParameters {
        let tcp = NWProtocolTCP.Options()
        tcp.noDelay = true
        tcp.enableKeepalive = true
        tcp.keepaliveIdle = keepaliveIdle
        tcp.keepaliveInterval = keepaliveInterval
        tcp.keepaliveCount = keepaliveCount
        tcp.connectionTimeout = connectionTimeout

        let tls = NWProtocolTLS.Options()
        let options = tls.securityProtocolOptions
        let secret = key.secret.withUnsafeBytes { DispatchData(bytes: $0) }
        let identity = Data(identityLabel.utf8).withUnsafeBytes { DispatchData(bytes: $0) }
        sec_protocol_options_add_pre_shared_key(options, secret as __DispatchData, identity as __DispatchData)
        if let suite = tls_ciphersuite_t(rawValue: presharedKeySuite) {
            sec_protocol_options_append_tls_ciphersuite(options, suite)
        }
        sec_protocol_options_set_min_tls_protocol_version(options, .TLSv12)
        sec_protocol_options_set_max_tls_protocol_version(options, .TLSv12)

        let parameters = NWParameters(tls: tls, tcp: tcp)
        parameters.allowLocalEndpointReuse = true
        return parameters
    }

    private static let identityLabel = "yl33ly-remote"
    private static let presharedKeySuite: UInt16 = 0x00A8
    private static let keepaliveIdle = 5
    private static let keepaliveInterval = 2
    private static let keepaliveCount = 3
    private static let connectionTimeout = 6
}
