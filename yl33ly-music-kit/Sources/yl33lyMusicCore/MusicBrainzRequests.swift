import Foundation

nonisolated enum MusicBrainzError: Error {
    case busy
}

actor MusicBrainzRequests {
    typealias Transport = @Sendable (URLRequest) async throws -> (Data, URLResponse)

    static let shared = MusicBrainzRequests(gap: .seconds(1)) { try await OutsideService.musicBrainz.data(for: $0) }
    static let attempts = 4

    private let gap: Duration
    private let send: Transport
    private var nextRequest = ContinuousClock.now

    init(gap: Duration, send: @escaping Transport) {
        self.gap = gap
        self.send = send
    }

    func data(for request: URLRequest) async throws -> Data {
        for attempt in 1...Self.attempts {
            let start = max(nextRequest, .now)
            nextRequest = start.advanced(by: gap)
            try await ContinuousClock().sleep(until: start)
            let (data, response) = try await send(request)
            switch (response as? HTTPURLResponse)?.statusCode {
            case 200: return data
            case 429, 503: nextRequest = max(nextRequest, .now.advanced(by: gap * attempt))
            default: throw URLError(.badServerResponse)
            }
        }
        throw MusicBrainzError.busy
    }
}
