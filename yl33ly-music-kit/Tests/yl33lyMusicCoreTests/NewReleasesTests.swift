import Foundation
import LibraryStore
import Testing
@testable import yl33lyMusicCore

@Suite("New releases")
@MainActor
struct NewReleasesTests {
    private let english = Locale(identifier: "en_US")

    private func track(_ id: String, artist: String, plays: Int = 0, starred: Bool = false) -> TrackRow {
        TrackRow(
            id: id, title: id, artist: artist, album: "", albumID: nil, albumArtist: artist, albumArtistID: artist,
            isStarred: starred, playCount: plays
        )
    }

    private func release(_ id: String, title: String = "Title", date: String) throws -> NewRelease {
        NewRelease(id: id, title: title, artist: "Artist", artistKey: "a1", kind: .album, date: try #require(ReleaseDate(date)))
    }

    @Test("Dates show only what MusicBrainz knows")
    func dates() throws {
        #expect(try #require(ReleaseDate("2027-03-12")).formatted(locale: english) == "Mar 12, 2027")
        #expect(try #require(ReleaseDate("2027-03")).formatted(locale: english) == "March 2027")
        #expect(try #require(ReleaseDate("2027")).formatted(locale: english) == "2027")
        #expect(ReleaseDate("") == nil)
        #expect(ReleaseDate("????-05") == nil)
    }

    @Test("Favorites come first, then the most played, up to the limit")
    func followed() async {
        var tracks = (0..<60).map { track("t\($0)", artist: "p\($0)", plays: 100 - $0) }
        tracks.append(track("f", artist: "loved", starred: true))
        tracks.append(track("n", artist: "never"))
        let picked = await FollowedArtists.pick(from: tracks)
        #expect(picked.count == FollowedArtists.limit)
        #expect(picked.prefix(3) == ["loved", "p0", "p1"])
        #expect(!picked.contains("never"))
    }

    @Test("Search results become releases of the followed artist")
    func decoding() throws {
        let json = """
        {"release-groups":[
        {"id":"g1","title":"Next","primary-type":"Album","first-release-date":"2027-03",
         "artist-credit":[{"name":"Guest","joinphrase":" & ","artist":{"id":"other"}},{"name":"Artist","artist":{"id":"m1"}}]},
        {"id":"g2","title":"Live","primary-type":"Album","secondary-types":["Live"],"first-release-date":"2026-01-01",
         "artist-credit":[{"name":"Artist","artist":{"id":"m1"}}]},
        {"id":"g3","title":"No date","primary-type":"Single","artist-credit":[{"name":"Artist","artist":{"id":"m1"}}]}
        ]}
        """
        let found = try ReleaseGroupSearch.decode(Data(json.utf8), artistKeys: ["m1": "a1"])
        #expect(found.map(\.id) == ["g1"])
        #expect(found.first?.artist == "Guest & Artist")
        #expect(found.first?.artistKey == "a1")
        #expect(ReleaseGroupSearch.url(artistIDs: [], now: Date()) == nil)
    }

    @Test("Upcoming releases lead, and owned ones are marked")
    func arrangement() async throws {
        let now = try #require(ReleaseDate("2026-12-22")).start
        let releases = [
            try release("old", title: "Record", date: "2026-10-01"), try release("new", date: "2026-12-01"),
            try release("later", date: "2027-06"), try release("soon", date: "2027-01-15"),
        ]
        let albums = [
            AlbumRow(id: "al1", name: "record (Deluxe Edition)", artist: "Artist", artistID: "a1"),
            AlbumRow(id: "al2", name: "Title", artist: "Someone", artistID: "a2"),
        ]
        let items = await NewReleaseItem.arrange(releases, albums: albums, covers: ArtistCovers(), now: now)
        #expect(items.map(\.id) == ["soon", "later", "new", "old"])
        #expect(items.map(\.isUpcoming) == [true, true, false, false])
        #expect(items.map(\.albumID) == [nil, nil, nil, "al1"])
    }

    @Test("MusicBrainz is asked at most once a day")
    func interval() {
        let now = Date()
        #expect(NewReleases.isDue(lastCheck: nil, lastFailure: nil, now: now))
        #expect(!NewReleases.isDue(lastCheck: now.addingTimeInterval(-3_600 * 23), lastFailure: nil, now: now))
        #expect(NewReleases.isDue(lastCheck: now.addingTimeInterval(-3_600 * 25), lastFailure: nil, now: now))
        #expect(!NewReleases.isDue(lastCheck: nil, lastFailure: now.addingTimeInterval(-60), now: now))
    }
}
