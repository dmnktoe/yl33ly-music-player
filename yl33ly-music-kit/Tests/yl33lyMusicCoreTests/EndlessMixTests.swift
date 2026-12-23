import LibraryStore
import Testing
@testable import yl33lyMusicCore

@Suite("Endless mix")
struct EndlessMixTests {
    private func track(_ id: String, artist: String) -> TrackRow {
        TrackRow(id: id, title: id, artist: artist, album: "", albumID: nil, albumArtist: artist, albumArtistID: nil)
    }

    private func varied(_ count: Int, prefix: String = "t") -> [TrackRow] {
        (0..<count).map { track("\(prefix)\($0)", artist: "\(prefix)\($0)") }
    }

    @Test("More tracks are due before the queue runs out")
    func lowWater() {
        #expect(EndlessMix.needsMore(upcoming: 0))
        #expect(EndlessMix.needsMore(upcoming: EndlessMix.lowWater - 1))
        #expect(!EndlessMix.needsMore(upcoming: EndlessMix.lowWater))
    }

    @Test("The first batch leaves out the seed that already plays")
    func firstBatch() {
        let seed = track("seed", artist: "Seed")
        var mix = EndlessMix(name: "Seed", artistKey: "seed", seed: seed)
        let ids = mix.pick(from: [seed] + varied(60), after: [seed])
        #expect(!ids.contains("seed"))
        #expect(ids.count == EndlessMix.batch)
        #expect(Set(ids).count == ids.count)
    }

    @Test("A track is offered only once per mix")
    func noRepeats() {
        let seed = track("seed", artist: "Seed")
        var mix = EndlessMix(name: "Seed", artistKey: "seed", seed: seed)
        let pool = varied(40)
        let first = mix.pick(from: pool, after: [seed])
        let second = mix.pick(from: pool, after: [])
        #expect(Set(first).isDisjoint(with: second))
        #expect(second.count == 40 - EndlessMix.batch)
        let third = mix.pick(from: pool, after: [])
        #expect(third.isEmpty)
    }

    @Test("One artist appears at most twice in any eight tracks")
    func artistLimit() {
        var mix = EndlessMix(name: "Seed", artistKey: "seed", seed: track("seed", artist: "Seed"))
        let same = (0..<20).map { track("s\($0)", artist: "Same") }
        let rows = same + varied(20)
        let names = Dictionary(uniqueKeysWithValues: rows.map { ($0.id, $0.artist) })
        let picked = mix.pick(from: rows, after: [track("x", artist: "Same"), track("y", artist: "Same")])
        let artists = ["Same", "Same"] + picked.compactMap { names[$0] }
        #expect(!picked.isEmpty)
        for start in 0...(artists.count - EndlessMix.artistWindow) {
            let window = artists[start..<(start + EndlessMix.artistWindow)]
            #expect(window.count(where: { $0 == "Same" }) <= EndlessMix.artistLimit)
        }
    }

    @Test("Suggestions of several seeds take turns")
    func interleaving() {
        let merged = EndlessMix.interleaved([varied(3, prefix: "a"), varied(1, prefix: "b")])
        #expect(merged.map(\.id) == ["a0", "b0", "a1", "a2"])
        #expect(EndlessMix.interleaved([]).isEmpty)
    }
}
