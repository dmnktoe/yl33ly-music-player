import Foundation
import Testing
@testable import yl33lyMusicCore

@Suite("MusicBrainz requests")
struct MusicBrainzRequestsTests {
    private actor Server {
        private var statuses: [Int]
        private(set) var requestCount = 0

        init(statuses: [Int]) { self.statuses = statuses }

        func answer(_ request: URLRequest) throws -> (Data, URLResponse) {
            requestCount += 1
            let status = statuses.count > 1 ? statuses.removeFirst() : statuses[0]
            let url = try #require(request.url)
            let response = try #require(HTTPURLResponse(url: url, statusCode: status, httpVersion: nil, headerFields: nil))
            return (Data("ok".utf8), response)
        }
    }

    private func requests(to server: Server) -> MusicBrainzRequests {
        MusicBrainzRequests(gap: .milliseconds(1)) { try await server.answer($0) }
    }

    private func request() throws -> URLRequest {
        URLRequest(url: try #require(URL(string: "https://musicbrainz.org/ws/2/release/1")))
    }

    @Test("A busy server is asked again")
    func retries() async throws {
        let server = Server(statuses: [503, 429, 200])
        let data = try await requests(to: server).data(for: request())
        #expect(data == Data("ok".utf8))
        #expect(await server.requestCount == 3)
    }

    @Test("A server that stays busy is reported as busy")
    func staysBusy() async throws {
        let server = Server(statuses: [503])
        let request = try request()
        await #expect(throws: MusicBrainzError.busy) { try await requests(to: server).data(for: request) }
        #expect(await server.requestCount == MusicBrainzRequests.attempts)
    }

    @Test("Other errors are not repeated")
    func missing() async throws {
        let server = Server(statuses: [404])
        let request = try request()
        await #expect(throws: URLError.self) { try await requests(to: server).data(for: request) }
        #expect(await server.requestCount == 1)
    }
}
