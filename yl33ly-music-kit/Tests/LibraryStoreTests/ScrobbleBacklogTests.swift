import Foundation
import LibraryStore
import NavidromeKit
import Synchronization
import Testing

@Suite("Scrobble backlog")
struct ScrobbleBacklogTests {
    private final class ScriptedServer: HTTPTransport {
        enum Answer: Sendable {
            case accepted
            case signInPage
            case status(Int)
            case rejected(code: Int)
        }

        private struct State: Sendable {
            var answers: [Answer]
            var received: [String] = []
        }

        private let state: Mutex<State>

        init(_ answers: [Answer]) {
            state = Mutex(State(answers: answers))
        }

        var received: [String] { state.withLock { $0.received } }

        func send(_ request: URLRequest) async throws -> (Data, HTTPURLResponse) {
            let url = request.url ?? URL(filePath: "/")
            let items = URLComponents(url: url, resolvingAgainstBaseURL: false)?.queryItems ?? []
            let answer = state.withLock { state -> Answer in
                state.received.append(items.first { $0.name == "id" }?.value ?? "")
                return state.answers.isEmpty ? .accepted : state.answers.removeFirst()
            }
            let (status, type, body): (Int, String, String) = switch answer {
            case .accepted:
                (200, "application/json", #"{"subsonic-response":{"status":"ok","version":"1.16.1"}}"#)
            case .signInPage:
                (200, "text/html", "<html><body>Sign in to this network</body></html>")
            case .status(let code):
                (code, "text/html", "<html><body>Not allowed</body></html>")
            case .rejected(let code):
                (
                    200, "application/json",
                    #"{"subsonic-response":{"status":"failed","version":"1.16.1","error":{"code":\#(code),"message":"Rejected"}}}"#
                )
            }
            let response = HTTPURLResponse(
                url: url, statusCode: status, httpVersion: "HTTP/1.1", headerFields: ["Content-Type": type]
            )!
            return (Data(body.utf8), response)
        }
    }

    private let first = Date(timeIntervalSince1970: 1_800_000_000)

    private func backlog(_ answers: [ScriptedServer.Answer]) -> (ScrobbleBacklog, ScriptedServer, SubsonicClient, URL) {
        let root = URL.temporaryDirectory.appending(path: "yl33lyMusicTests-\(UUID().uuidString)")
        let server = ScriptedServer(answers)
        let client = SubsonicClient(configuration: Harness.configuration, transport: server)
        return (ScrobbleBacklog(fileURL: root.appending(path: "scrobbles.json")), server, client, root)
    }

    @Test(
        "An answer that doesn't come from the music server keeps every queued play",
        arguments: [ScriptedServer.Answer.signInPage, .status(403), .status(401), .status(429), .rejected(code: 0)]
    )
    func keepsPlays(answer: ScriptedServer.Answer) async {
        let (backlog, server, client, root) = backlog([answer])
        defer { try? FileManager.default.removeItem(at: root) }

        #expect(await backlog.submit(trackID: "t1", playedAt: first, using: client) == false)
        #expect(await backlog.pending.map(\.trackID) == ["t1"])
        #expect(server.received == ["t1"])

        #expect(await backlog.submit(trackID: "t2", playedAt: first.addingTimeInterval(300), using: client))
        #expect(server.received == ["t1", "t1", "t2"])
        #expect(await backlog.pending.isEmpty)
    }

    @Test("A play of a song the server no longer has is dropped and the rest goes out")
    func dropsRejectedPlay() async {
        let (backlog, server, client, root) = backlog([.status(503), .rejected(code: 70)])
        defer { try? FileManager.default.removeItem(at: root) }

        #expect(await backlog.submit(trackID: "gone", playedAt: first, using: client) == false)
        #expect(await backlog.submit(trackID: "t2", playedAt: first.addingTimeInterval(300), using: client))
        #expect(server.received == ["gone", "gone", "t2"])
        #expect(await backlog.pending.isEmpty)
    }
}
