import Foundation

public struct PlayRecord: Sendable, Hashable, Identifiable {
    public let id: Int64
    public let trackID: String
    public let playedAt: Date

    public init(id: Int64, trackID: String, playedAt: Date) {
        self.id = id
        self.trackID = trackID
        self.playedAt = playedAt
    }
}

extension PlayRecord: Decodable {
    private enum CodingKeys: String, CodingKey {
        case id
        case trackID = "mediaFileId"
        case playedAt = "submissionTime"
    }

    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(Int64.self, forKey: .id)
        trackID = try container.decode(String.self, forKey: .trackID)
        playedAt = Date(timeIntervalSince1970: TimeInterval(try container.decode(Int64.self, forKey: .playedAt)))
    }
}

public enum PlayHistoryError: Error, Sendable, Hashable {
    case unsupported
    case passwordRequired
    case insecureConnection
}

extension SubsonicClient {
    static let historyEndpoint = "api/scrobble"
    static let loginEndpoint = "auth/login"
    static let historyPageSize = 2000

    public func playHistory(since start: Date? = nil) async throws -> [PlayRecord] {
        try await playHistory(since: start, pageSize: Self.historyPageSize)
    }

    func playHistory(since start: Date?, pageSize: Int) async throws -> [PlayRecord] {
        let token = try await nativeToken()
        var records: [PlayRecord] = []
        var seen = Set<Int64>()
        var offset = 0
        while true {
            try Task.checkCancellation()
            let page = try await historyPage(offset: offset, count: pageSize, since: start, token: token)
            let fresh = page.filter { seen.insert($0.id).inserted }
            records.append(contentsOf: fresh)
            if page.count < pageSize || fresh.isEmpty { break }
            offset += page.count
        }
        return records
    }

    private struct Login: Decodable {
        let token: String
    }

    private func nativeToken() async throws -> String {
        guard case .password(let username, let password) = configuration.credentials else {
            throw PlayHistoryError.passwordRequired
        }
        guard configuration.protectsPassword else { throw PlayHistoryError.insecureConnection }
        guard try await ping().isNavidrome else { throw PlayHistoryError.unsupported }
        var request = URLRequest(url: configuration.baseURL.appending(path: Self.loginEndpoint))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(["username": username, "password": password])
        let data = try await sendNative(request)
        guard let login = try? JSONDecoder().decode(Login.self, from: data), !login.token.isEmpty else {
            throw NavidromeError.decoding(endpoint: Self.loginEndpoint, description: "no token")
        }
        return login.token
    }

    private func historyPage(offset: Int, count: Int, since start: Date?, token: String) async throws -> [PlayRecord] {
        var query = Query()
        query.add("_start", offset)
        query.add("_end", offset + count)
        query.add("_sort", "id")
        query.add("_order", "ASC")
        query.add("from", start.map { Int($0.timeIntervalSince1970.rounded(.down)) })
        let base = configuration.baseURL.appending(path: Self.historyEndpoint)
        var components = URLComponents(url: base, resolvingAgainstBaseURL: false)
        components?.percentEncodedQuery = Query.formEncoded(query.items)
        var request = URLRequest(url: components?.url ?? base)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "X-ND-Authorization")
        let data = try await sendNative(request)
        do {
            return try JSONDecoder().decode([PlayRecord].self, from: data)
        } catch {
            throw NavidromeError.decoding(endpoint: Self.historyEndpoint, description: String(describing: error))
        }
    }

    private func sendNative(_ request: URLRequest) async throws -> Data {
        var request = request
        request.cachePolicy = .reloadIgnoringLocalCacheData
        let data: Data
        let response: HTTPURLResponse
        do {
            (data, response) = try await transport.send(request)
        } catch let error as URLError {
            if error.code == .cancelled { throw CancellationError() }
            throw NavidromeError.transport(error.code)
        }
        switch response.statusCode {
        case 200..<300: return data
        case 404, 405, 501: throw PlayHistoryError.unsupported
        default: throw NavidromeError.http(statusCode: response.statusCode)
        }
    }
}
