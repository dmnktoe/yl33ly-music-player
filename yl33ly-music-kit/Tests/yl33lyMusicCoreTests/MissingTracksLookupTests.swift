import Foundation
import LibraryStore
import NavidromeKit
import Testing
@testable import yl33lyMusicCore

private let releaseID = "3f1b1c5e-6d0f-4a43-9a3b-0c9d3a5b7e11"

@Suite("Missing album tracks")
@MainActor
struct MissingTracksLookupTests {
    private let owned = TrackRow(
        id: "one", title: "Intro", artist: "Artist", album: "Album", albumID: "album", albumArtist: "Artist",
        albumArtistID: nil, trackNumber: 1, discNumber: 1
    )
    private let released = [
        ReleaseTrack(disc: 1, position: 1, number: "1", title: "Intro", duration: nil),
        ReleaseTrack(disc: 1, position: 2, number: "2", title: "Finale", duration: 90),
    ]

    @Test("The default applies until the album page chooses otherwise")
    func choice() async throws {
        let lookup = MissingTracksLookup()
        await lookup.loadAlbum { try Self.album(musicBrainzID: releaseID) }
        #expect(lookup.request(byDefault: false) == nil)
        #expect(lookup.request(byDefault: true) != nil)
        lookup.choice = false
        #expect(lookup.request(byDefault: true) == nil)
    }

    @Test("Turning MusicBrainz off ends the lookup")
    func notAllowed() async throws {
        let lookup = MissingTracksLookup()
        await lookup.loadAlbum { try Self.album(musicBrainzID: releaseID) }
        lookup.choice = true
        lookup.isAllowed = false
        #expect(lookup.request(byDefault: true) == nil)
        #expect(!lookup.isAvailable)
        #expect(!lookup.canRetry(byDefault: true))
    }

    @Test("An album without a release ID asks for nothing")
    func noReleaseID() async throws {
        let lookup = MissingTracksLookup()
        await lookup.loadAlbum { try Self.album(musicBrainzID: "") }
        #expect(lookup.request(byDefault: true) == nil)
        #expect(lookup.releaseURL == nil)
        #expect(!lookup.canRetry(byDefault: true))
    }

    @Test("A failed track list can be loaded again")
    func retry() async throws {
        let lookup = MissingTracksLookup()
        await lookup.loadAlbum { try Self.album(musicBrainzID: releaseID) }
        let first = lookup.request(byDefault: true)
        await lookup.loadTracks(for: first) { _ in throw URLError(.timedOut) }
        #expect(lookup.canRetry(byDefault: true))
        #expect(lookup.match([owned], byDefault: true) == nil)

        lookup.retry()
        let second = lookup.request(byDefault: true)
        #expect(second != first)
        let released = released
        await lookup.loadTracks(for: second) { _ in released }
        #expect(!lookup.canRetry(byDefault: true))
        #expect(lookup.match([owned], byDefault: true) == .matched(missing: [released[1]], placements: [:]))
        #expect(lookup.match([owned], byDefault: false) == nil)
    }

    @Test("A failed album lookup is retried before the track list")
    func albumRetry() async {
        let lookup = MissingTracksLookup()
        await lookup.loadAlbum { throw URLError(.notConnectedToInternet) }
        #expect(lookup.canRetry(byDefault: false))
        lookup.retry()
        #expect(lookup.albumRetry == 1)
    }

    @Test("Missing tracks sit between the owned ones")
    func arrangement() {
        let last = TrackRow(
            id: "three", title: "Coda", artist: "Artist", album: "Album", albumID: "album", albumArtist: "Artist",
            albumArtistID: nil, trackNumber: 3, discNumber: 0
        )
        let entries = AlbumListEntry.arrange([owned, last], missing: [released[1]], placements: [:])
        #expect(entries.map(\.position) == [1, 2, 3])
        #expect(entries.map(\.index) == [0, nil, 1])
        #expect(entries.allSatisfy { $0.disc == 1 })
    }

    private static func album(musicBrainzID: String) throws -> Album {
        try JSONDecoder().decode(Album.self, from: Data("""
        {"id":"album","name":"Album","musicBrainzId":"\(musicBrainzID)"}
        """.utf8))
    }
}
