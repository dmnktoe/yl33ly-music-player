import Foundation
import LibraryStore
import Testing
@testable import yl33lyMusicCore

@Suite("Home mixes")
struct HomeMixTests {
    private func track(
        _ id: String, artist: String = "Artist", album: String = "Album", genre: String = "Rock", year: Int = 1990,
        trackNumber: Int = 0, duration: Int = 0, rating: Int = 0, isStarred: Bool = false, playCount: Int = 0,
        lastPlayed: Date? = nil, cover: String? = nil
    ) -> TrackRow {
        TrackRow(
            id: id, title: id, artist: artist, album: album, albumID: album, albumArtist: artist, albumArtistID: artist,
            genre: genre, year: year, trackNumber: trackNumber, duration: duration, rating: rating, isStarred: isStarred,
            playCount: playCount, lastPlayed: lastPlayed, coverArt: cover
        )
    }

    // MARK: - Decades

    @Test("Decades: only the five shown decades, in order, empty ones left out")
    func decadeBuckets() {
        let decades = Decade.group([
            track("a", year: 1975), track("b", year: 1984), track("c", year: 2003),
            track("d", year: 2029), track("e", year: 0), track("f", year: 1989),
        ], minimumSongs: 1)
        #expect(decades.map(\.startYear) == [1980, 2000, 2020])
        #expect(decades.first?.trackIDs.sorted() == ["b", "f"])
    }

    @Test("Decades: songs play by year, then album and track number")
    func decadeOrder() {
        let decades = Decade.group([
            track("late", album: "A", year: 1999),
            track("second", album: "B", year: 1991, trackNumber: 2),
            track("first", album: "B", year: 1991, trackNumber: 1),
            track("early", album: "Z", year: 1990),
        ], minimumSongs: 1)
        #expect(decades.first?.trackIDs == ["early", "first", "second", "late"])
    }

    @Test("Decades: the most played covers lead the mosaic")
    func decadeCovers() {
        let decades = Decade.group([
            track("a", year: 2011, playCount: 1, cover: "quiet"),
            track("b", year: 2012, playCount: 9, cover: "loud"),
            track("c", year: 2013, playCount: 4, cover: "middle"),
            track("d", year: 2014, cover: "never"),
            track("e", year: 2015, cover: "silent"),
            track("f", year: 2016, playCount: 2, cover: "loud"),
        ], minimumSongs: 1)
        #expect(decades.first?.coverIDs == ["loud", "middle", "quiet", "never"])
    }

    @Test("Decades: a decade needs ten songs to show")
    func decadeMinimum() {
        let eighties = (0..<9).map { track("e\($0)", year: 1985) }
        let nineties = (0..<10).map { track("n\($0)", year: 1995) }
        #expect(Decade.group(eighties + nineties).map(\.startYear) == [1990])
    }
}
