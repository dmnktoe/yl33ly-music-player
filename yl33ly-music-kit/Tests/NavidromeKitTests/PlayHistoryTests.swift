import Foundation
import Testing
@testable import NavidromeKit

@Suite("Play history")
struct PlayHistoryTests {
    private static let login = Data(#"{"id":"u1","name":"Anna","username":"anna","isAdmin":false,"token":"jwt-1"}"#.utf8)

    private static let ping = info(type: "navidrome")

    private static func info(type: String) -> Data {
        Data(#"{"subsonic-response":{"status":"ok","version":"1.16.1","type":"\#(type)","openSubsonic":true}}"#.utf8)
    }

    private static func client(
        configuration: ServerConfiguration = TestServer.configuration, ping: Data = ping,
        _ handler: @escaping @Sendable (URLRequest) -> MockTransport.Stub
    ) -> (SubsonicClient, MockTransport) {
        TestServer.client(configuration: configuration) { request in
            request.url?.path().hasSuffix("/rest/ping.view") == true ? .init(data: ping) : handler(request)
        }
    }

    private static func page(_ ids: ClosedRange<Int>) -> Data {
        let rows = ids.map { #"{"id":\#($0),"mediaFileId":"track-\#($0)","submissionTime":\#(1_765_000_000 + $0 * 60)}"# }
        return Data("[\(rows.joined(separator: ","))]".utf8)
    }

    private static func server(_ request: URLRequest) -> MockTransport.Stub {
        guard request.url?.path() == "/api/scrobble" else { return .init(data: login) }
        switch request.parameters["_start"]?.first {
        case "0": return .init(data: page(1...2))
        case "2": return .init(data: page(3...4))
        default: return .init(data: page(5...5))
        }
    }

    @Test("Signs in once, then reads page after page until one comes back short")
    func pages() async throws {
        let (client, transport) = Self.client { Self.server($0) }
        let records = try await client.playHistory(since: nil, pageSize: 2)

        #expect(records.map(\.id) == [1, 2, 3, 4, 5])
        #expect(records.first?.trackID == "track-1")
        #expect(records.first?.playedAt == Date(timeIntervalSince1970: 1_765_000_060))

        let requests = transport.recorded
        #expect(requests.map { $0.url?.path() } == ["/rest/ping.view", "/auth/login", "/api/scrobble", "/api/scrobble", "/api/scrobble"])
        let signIn = requests[1]
        #expect(signIn.httpMethod == "POST")
        let body = try JSONDecoder().decode([String: String].self, from: try #require(signIn.httpBody))
        #expect(body == ["username": "anna", "password": "sesame"])

        let second = requests[3]
        #expect(second.value(forHTTPHeaderField: "X-ND-Authorization") == "Bearer jwt-1")
        #expect(second.parameters["_start"] == ["2"])
        #expect(second.parameters["_end"] == ["4"])
        #expect(second.parameters["_sort"] == ["id"])
        #expect(second.parameters["_order"] == ["ASC"])
        #expect(second.parameters["from"] == nil)
        #expect(second.url?.absoluteString.contains("sesame") == false)
    }

    @Test("A start date is sent as seconds since 1970")
    func since() async throws {
        let (client, transport) = Self.client { request in
            request.url?.path() == "/api/scrobble" ? .init(data: Data("[]".utf8)) : .init(data: Self.login)
        }
        let records = try await client.playHistory(since: Date(timeIntervalSince1970: 1_765_000_123.9))

        #expect(records.isEmpty)
        #expect(transport.recorded.last?.parameters["from"] == ["1765000123"])
    }

    @Test("A server that repeats a page doesn't keep the client reading")
    func repeatedPage() async throws {
        let (client, transport) = Self.client { request in
            request.url?.path() == "/api/scrobble" ? .init(data: Self.page(1...2)) : .init(data: Self.login)
        }
        let records = try await client.playHistory(since: nil, pageSize: 2)

        #expect(records.map(\.id) == [1, 2])
        #expect(transport.recorded.count == 4)
    }

    @Test("A server without the history reports that it isn't supported")
    func unsupported() async {
        let (client, _) = Self.client { request in
            request.url?.path() == "/api/scrobble" ? .init(data: Data(), status: 404) : .init(data: Self.login)
        }
        await #expect(throws: PlayHistoryError.unsupported) {
            _ = try await client.playHistory()
        }
    }

    @Test("A server without Navidrome's sign-in reports that it isn't supported")
    func noNativeLogin() async {
        let (client, transport) = Self.client { _ in .init(data: Data(), status: 404) }
        await #expect(throws: PlayHistoryError.unsupported) {
            _ = try await client.playHistory()
        }
        #expect(transport.recorded.count == 2)
    }

    @Test("A web page in place of the sign-in's answer is a passing failure")
    func webPage() async {
        let (client, _) = Self.client { _ in .init(data: Data("<html></html>".utf8), contentType: "text/html") }
        await #expect(throws: NavidromeError.self) {
            _ = try await client.playHistory()
        }
    }

    @Test("Another server never gets the password")
    func otherServer() async {
        let (client, transport) = Self.client(ping: Self.info(type: "gonic")) { _ in .init(data: Self.login) }
        await #expect(throws: PlayHistoryError.unsupported) {
            _ = try await client.playHistory()
        }
        #expect(transport.recorded.map { $0.url?.path() } == ["/rest/ping.view"])
    }

    @Test("Plain http outside the local network never carries the password")
    func plainHTTP() async throws {
        let url = try #require(URL(string: "http://music.example.com"))
        let configuration = ServerConfiguration(baseURL: url, username: "anna", password: "sesame")
        let (client, transport) = Self.client(configuration: configuration) { _ in .init(data: Self.login) }
        await #expect(throws: PlayHistoryError.insecureConnection) {
            _ = try await client.playHistory()
        }
        #expect(transport.recorded.isEmpty)
    }

    @Test("Https and local addresses protect the password", arguments: [
        ("https://music.example.com", true), ("http://localhost:4533", true), ("http://192.168.1.4:4533", true),
        ("http://nas.local", true), ("http://[::1]:4533", true), ("http://[fd00::4]:4533", true),
        ("http://music.example.com", false), ("http://8.8.8.8", false), ("http://[2001:db8::1]:4533", false),
    ])
    func protection(address: String, isProtected: Bool) throws {
        let url = try #require(URL(string: address))
        #expect(ServerConfiguration(baseURL: url, username: "anna", password: "sesame").protectsPassword == isProtected)
    }

    @Test("A rejected password surfaces as the HTTP status")
    func wrongPassword() async {
        let (client, _) = Self.client { _ in .init(data: Data(#"{"error":"Invalid username or password"}"#.utf8), status: 401) }
        await #expect(throws: NavidromeError.http(statusCode: 401)) {
            _ = try await client.playHistory()
        }
    }

    @Test("An API key can't sign in to the history")
    func apiKey() async {
        let configuration = ServerConfiguration(
            baseURL: URL(string: "https://music.example.com")!,
            credentials: .apiKey("secret-123")
        )
        let (client, transport) = Self.client(configuration: configuration) { _ in .init(data: Self.login) }
        await #expect(throws: PlayHistoryError.passwordRequired) {
            _ = try await client.playHistory()
        }
        #expect(transport.recorded.isEmpty)
    }
}
