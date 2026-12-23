import Foundation
import Testing
@testable import yl33lyMusicCore

@Suite("Artist suggestions")
@MainActor
struct ArtistSuggestionTests {
    private let nirvana = "5b11f4ce-a62d-471e-81fc-a69a8278c7da"

    private func entries() throws -> [SimilarArtistEntry] {
        try JSONDecoder().decode([SimilarArtistEntry].self, from: Data("""
        [{"artist_mbid":"\(nirvana)","name":"Nirvana","comment":"US band","score":9,"reference_mbid":"s1"},
         {"artist_mbid":"m2","name":"Muse","comment":null,"score":8,"reference_mbid":"s1"},
         {"artist_mbid":"m3","name":"Blur","comment":"","score":7,"reference_mbid":"s1"},
         {"artist_mbid":"m4","name":"Oasis","comment":"","score":7,"reference_mbid":"s2"},
         {"artist_mbid":"m2","name":"Muse","comment":"","score":6,"reference_mbid":"s2"},
         {"artist_mbid":"m5","name":"Pulp","comment":"","score":6,"reference_mbid":"unknown"}]
        """.utf8))
    }

    @Test("Library artists are recognized by ID and by name")
    func knownArtists() {
        let library = LibraryArtists(
            [.init(id: "a1", name: "Nirvana (US)"), .init(id: "a2", name: "Björk")], musicBrainzIDs: ["a1": nirvana.uppercased()]
        )
        #expect(library.artist(musicBrainzID: nirvana, name: "Nirvana")?.id == "a1")
        #expect(library.artist(musicBrainzID: "other", name: "bjork")?.id == "a2")
        #expect(library.artist(musicBrainzID: "other", name: "Muse") == nil)
        #expect(library.musicBrainzID(key: "a1") == nirvana)
        #expect(library.musicBrainzID(key: "a2") == nil)
    }

    @Test("Suggestions leave out library artists, name their basis and take turns")
    func suggestions() throws {
        let library = LibraryArtists([.init(id: "a1", name: "Nirvana")])
        let found = SimilarArtistEntry.suggestions(from: try entries(), seeds: ["s1": "Radiohead", "s2": "Beatles"], library: library)
        #expect(found.map(\.name) == ["Muse", "Oasis", "Blur"])
        #expect(found.map(\.basedOn) == ["Radiohead", "Beatles", "Radiohead"])
    }

    @Test("One request covers several artists")
    func request() throws {
        let body = try #require(try SimilarArtistEntry.request(artistIDs: ["s1", "s2"]).httpBody)
        let json = try #require(try JSONSerialization.jsonObject(with: body) as? [[String: Any]])
        #expect(json.count == 1)
        #expect(json.first?["artist_mbids"] as? [String] == ["s1", "s2"])
        #expect(json.first?["algorithm"] is String)
    }

    @Test("ListenBrainz is off until it is turned on")
    func optIn() {
        #expect(!OutsideService.listenBrainz.isOnByDefault)
    }
}
