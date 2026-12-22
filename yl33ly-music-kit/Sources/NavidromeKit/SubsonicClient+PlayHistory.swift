import Foundation

public struct PlayedSong: Sendable, Hashable, Decodable {
    public let songID: String
    public let playedAt: Int

    enum CodingKeys: String, CodingKey {
        case songID = "mediaFileId"
        case playedAt = "submissionTime"
    }
}

extension SubsonicClient {
    static let playHistoryPage = 1000

    public func playHistory(since start: Int) async throws -> [PlayedSong]? {
        guard configuration.baseURL.scheme == "https", let token = try await webToken() else { return nil }
        var result: [PlayedSong] = []
        while true {
            let query = [
                URLQueryItem(name: "from", value: String(start)),
                URLQueryItem(name: "_sort", value: "id"), URLQueryItem(name: "_order", value: "ASC"),
                URLQueryItem(name: "_start", value: String(result.count)),
                URLQueryItem(name: "_end", value: String(result.count + Self.playHistoryPage)),
            ]
            var request = URLRequest(url: configuration.baseURL.appending(path: "api/scrobble").appending(queryItems: query))
            request.setValue("Bearer \(token)", forHTTPHeaderField: "X-ND-Authorization")
            guard let page: [PlayedSong] = try await web(request) else { return nil }
            result += page
            if page.count < Self.playHistoryPage { return result }
        }
    }

    private func webToken() async throws -> String? {
        struct Session: Decodable { let token: String }
        guard case .password(let username, let password) = configuration.credentials else { return nil }
        var request = URLRequest(url: configuration.baseURL.appending(path: "auth/login"))
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(["username": username, "password": password])
        let session: Session? = try await web(request)
        return session?.token
    }

    private func web<Value: Decodable>(_ request: URLRequest) async throws -> Value? {
        let data: Data
        let response: HTTPURLResponse
        do {
            (data, response) = try await transport.send(request)
        } catch let error as URLError {
            if error.code == .cancelled { throw CancellationError() }
            throw NavidromeError.transport(error.code)
        }
        switch response.statusCode {
        case 200..<300: break
        case 401, 403, 404, 405: return nil
        default: throw NavidromeError.http(statusCode: response.statusCode)
        }
        do {
            return try JSONDecoder().decode(Value.self, from: data)
        } catch {
            return nil
        }
    }
}
