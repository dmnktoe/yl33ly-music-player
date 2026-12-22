import Foundation
import Testing
@testable import NavidromeKit

@Suite("Play history")
struct PlayHistoryRequestTests {
    @Test("The history is read page by page with a session token")
    func pages() async throws {
        let (client, transport) = TestServer.client { request in
            if request.url?.path().hasSuffix("auth/login") == true { return .init(data: Data(#"{"token":"abc","id":"u"}"#.utf8)) }
            let start = Int(request.parameters["_start"]?.first ?? "") ?? 0
            let count = start == 0 ? SubsonicClient.playHistoryPage : 2
            let plays = (0..<count).map { #"{"id":\#(start + $0),"mediaFileId":"s\#(start + $0)","submissionTime":\#(1_700_000_000 + $0)}"# }
            return .init(data: Data("[\(plays.joined(separator: ","))]".utf8))
        }
        let plays = try #require(try await client.playHistory(since: 5))
        #expect(plays.count == SubsonicClient.playHistoryPage + 2)
        #expect(plays.first == PlayedSong(songID: "s0", playedAt: 1_700_000_000))
        #expect(transport.recorded.count == 3)
        #expect(transport.recorded.last?.value(forHTTPHeaderField: "X-ND-Authorization") == "Bearer abc")
        #expect(transport.recorded.last?.parameters["from"] == ["5"])
    }

    @Test("Servers without a readable history answer nothing")
    func unavailable() async throws {
        let (client, _) = TestServer.client { request in
            request.url?.path().hasSuffix("auth/login") == true
                ? .init(data: Data(#"{"token":"abc"}"#.utf8)) : .init(data: Data(), status: 404)
        }
        #expect(try await client.playHistory(since: 0) == nil)
    }

    @Test("The password is never sent without encryption")
    func requiresEncryption() async throws {
        let configuration = ServerConfiguration(baseURL: URL(string: "http://music.example.com")!, username: "anna", password: "sesame")
        let (client, transport) = TestServer.client(configuration: configuration) { _ in .init(data: Data()) }
        #expect(try await client.playHistory(since: 0) == nil)
        #expect(transport.recorded.isEmpty)
    }
}
