import LibraryStore
import Testing

@Suite("Playlist filters")
struct TrackFacetsTests {
    private func track(_ id: String, genre: String = "", bpm: Int = 0, moods: [String] = []) -> TrackRow {
        TrackRow(
            id: id, title: id, artist: "Artist", album: "Album", albumID: "album", albumArtist: "Artist", albumArtistID: "artist",
            genre: genre, bpm: bpm, moods: moods
        )
    }

    private func tracks(_ prefix: String, _ count: Int, genre: String = "", bpm: Int = 0, moods: [String] = []) -> [TrackRow] {
        (0..<count).map { track("\(prefix)\($0)", genre: genre, bpm: bpm, moods: moods) }
    }

    @Test("Moods come before genres, both by the number of their songs")
    func order() {
        let facets = TrackFacets(tracks("a", 3, genre: "Ambient") + tracks("b", 5, genre: "Punk") + tracks("c", 4, genre: "Jazz"))
        #expect(facets.all == [.mood(.energetic), .mood(.chill), .genre("Punk"), .genre("Jazz"), .genre("Ambient")])
    }

    @Test("A filter for too few or for all songs is left out")
    func usefulOnly() {
        #expect(TrackFacets(tracks("a", 6, genre: "Jazz")).all.isEmpty)
        #expect(TrackFacets(tracks("a", 6, genre: "Jazz") + tracks("b", 2, genre: "Blues")).all == [.genre("Jazz")])
    }

    @Test("Tags of the files and tags from outside give moods")
    func tags() {
        let rows = tracks("a", 3, moods: ["Melancholic"]) + tracks("b", 3)
        let facets = TrackFacets(rows, tags: ["b0": ["happy"], "b1": ["feel-good"], "b2": ["Cheerful"]])
        #expect(Set(facets.all) == [.mood(.melancholic), .mood(.happy)])
        #expect(facets.contains("a0", in: .mood(.melancholic)))
        #expect(!facets.contains("b0", in: .mood(.melancholic)))
        #expect(facets.contains("b0", in: nil))
    }

    @Test("A fast tempo is energetic unless the song is tagged as calm")
    func tempo() {
        #expect(TrackMood.moods(of: [], bpm: 140) == [.energetic])
        #expect(TrackMood.moods(of: [], bpm: 100).isEmpty)
        #expect(TrackMood.moods(of: ["Chillout"], bpm: 140) == [.chill])
    }

    @Test("Short words match whole words only")
    func wholeWords() {
        #expect(TrackMood.moods(of: ["Deep House"]) == [.party])
        #expect(TrackMood.moods(of: ["Household", "Darkness", "Glove"]).isEmpty)
    }
}
