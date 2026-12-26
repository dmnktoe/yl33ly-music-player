import Foundation
import NavidromeKit
import Testing
@testable import yl33lyMusicCore

@Suite("Radio station order")
@MainActor
struct RadioStationOrderTests {
    private func stations() throws -> [InternetRadioStation] {
        try JSONDecoder().decode([InternetRadioStation].self, from: Data("""
        [
            {"id": "a", "name": "A", "streamUrl": "https://example.com/a"},
            {"id": "b", "name": "B", "streamUrl": "https://example.com/b"},
            {"id": "x", "name": "X"},
            {"id": "c", "name": "C", "streamUrl": "https://example.com/c"}
        ]
        """.utf8))
    }

    @Test("Goes round in both directions and passes stations without a stream")
    func goesRound() throws {
        let all = try stations()
        #expect(RadioPlayer.adjacentStation(to: all[1], by: 1, in: all)?.id == "c")
        #expect(RadioPlayer.adjacentStation(to: all[3], by: 1, in: all)?.id == "a")
        #expect(RadioPlayer.adjacentStation(to: all[0], by: -1, in: all)?.id == "c")
    }

    @Test("Starts at the end it comes from when nothing is chosen")
    func startsAtEnd() throws {
        let all = try stations()
        #expect(RadioPlayer.adjacentStation(to: nil, by: 1, in: all)?.id == "a")
        #expect(RadioPlayer.adjacentStation(to: nil, by: -1, in: all)?.id == "c")
        #expect(RadioPlayer.adjacentStation(to: nil, by: 1, in: []) == nil)
    }

    @Test("Passes stations that failed and stops when all of them did")
    func passesFailed() throws {
        let all = try stations()
        #expect(RadioPlayer.adjacentStation(to: all[0], by: 1, in: all, skipping: ["a", "b"])?.id == "c")
        #expect(RadioPlayer.adjacentStation(to: all[0], by: -1, in: all, skipping: ["a", "c"])?.id == "b")
        #expect(RadioPlayer.adjacentStation(to: all[3], by: 1, in: all, skipping: ["a", "b", "c"]) == nil)
    }
}
