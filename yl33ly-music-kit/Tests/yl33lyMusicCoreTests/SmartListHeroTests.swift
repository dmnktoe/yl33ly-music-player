import Foundation
import LibraryStore
import Testing
@testable import yl33lyMusicCore

@Suite("Favorites and Most Played headers")
struct SmartListHeroTests {
    private func track(
        _ id: String, artist: String = "Artist", playCount: Int = 0, isStarred: Bool = false, cover: String? = nil
    ) -> TrackRow {
        TrackRow(
            id: id, title: id, artist: artist, album: "Album", albumID: "album", albumArtist: artist, albumArtistID: artist,
            isStarred: isStarred, playCount: playCount, coverArt: cover
        )
    }

    @Test("Artists rank by their plays, ties by name")
    func artistsByPlays() {
        let leaders = PlayLeader.artists(of: [
            track("a", artist: "Quiet", playCount: 3),
            track("b", artist: "Loud", playCount: 40),
            track("c", artist: "Quiet", playCount: 9),
            track("d", artist: "Also", playCount: 12),
        ])
        #expect(leaders.map(\.name) == ["Loud", "Also", "Quiet"])
        #expect(leaders.map(\.plays) == [40, 12, 12])
    }

    @Test("The artist ranking stops at its limit")
    func artistLimit() {
        let rows = (1...6).map { track("t\($0)", artist: "Artist \($0)", playCount: $0) }
        #expect(PlayLeader.artists(of: rows, limit: 4).map(\.plays) == [6, 5, 4, 3])
    }

    @Test("Favorites lead with one song per cover, five at most")
    func favoriteLeaders() {
        let rows = [
            track("a", isStarred: true, cover: "one"),
            track("b", isStarred: true, cover: "one"),
            track("c", isStarred: true),
            track("d", isStarred: true, cover: "two"),
            track("e", cover: "three"),
        ] + (1...6).map { track("more\($0)", isStarred: true, cover: "more\($0)") }
        let arrangement = FavoritesArrangement.make(rows, order: .title)
        #expect(arrangement.leaders.map(\.id) == ["a", "d", "more1", "more2", "more3"])
        #expect(arrangement.leaders.compactMap(\.coverArt) == Array(arrangement.coverIDs.prefix(5)))
    }
}
