import Foundation

public enum RemoteWire {
    public static let version = 1
    public static let maximumFrame = 4 * 1024 * 1024

    public static func encode(_ value: some Encodable) -> Data? {
        try? JSONEncoder().encode(value)
    }

    public static func decode<Value: Decodable>(_ type: Value.Type, from data: Data) -> Value? {
        try? JSONDecoder().decode(type, from: data)
    }
}

public struct RemoteFramer: Sendable {
    public enum Failure: Error, Equatable {
        case oversized
    }

    private var buffer = Data()

    public init() {}

    public static func frame(_ payload: Data) -> Data {
        let count = UInt32(payload.count)
        var frame = Data([UInt8(count >> 24 & 0xFF), UInt8(count >> 16 & 0xFF), UInt8(count >> 8 & 0xFF), UInt8(count & 0xFF)])
        frame.append(payload)
        return frame
    }

    public mutating func append(_ data: Data) throws -> [Data] {
        buffer.append(data)
        var payloads: [Data] = []
        while buffer.count >= Self.header {
            let length = buffer.prefix(Self.header).reduce(0) { $0 << 8 | Int($1) }
            guard length <= RemoteWire.maximumFrame else { throw Failure.oversized }
            guard buffer.count >= Self.header + length else { break }
            payloads.append(Data(buffer.dropFirst(Self.header).prefix(length)))
            buffer = Data(buffer.dropFirst(Self.header + length))
        }
        return payloads
    }

    private static let header = 4
}
