public struct RemoteRetry: Sendable, Equatable {
    public private(set) var failures = 0

    public init() {}

    public var isPersistent: Bool { failures > Self.quickLimit }

    public mutating func delayAfterFailure() -> Duration {
        failures += 1
        return isPersistent ? Self.slowDelay : Self.quickDelay * failures
    }

    public static let quickDelay: Duration = .seconds(2)
    static let quickLimit = 4
    static let slowDelay: Duration = .seconds(30)
}
