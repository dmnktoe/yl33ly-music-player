import Foundation
import Testing
@testable import yl33lyMusicCore

@Suite("Artist profile")
struct ArtistProfileTests {
    private func profile(_ json: String) throws -> ArtistProfile {
        ArtistProfile(try JSONDecoder().decode(MusicBrainzArtist.self, from: Data(json.utf8)))
    }

    @Test("A band keeps its hometown, years and known links in a fixed order")
    func band() throws {
        let profile = try profile(#"""
        {
          "type": "Group",
          "area": {"name": "Germany"},
          "begin-area": {"name": "Berlin"},
          "life-span": {"begin": "2009-03", "end": "2015"},
          "relations": [
            {"type": "social network", "url": {"resource": "https://www.instagram.com/band"}},
            {"type": "official homepage", "url": {"resource": "https://band.example"}},
            {"type": "social network", "url": {"resource": "https://instagram.com/second"}},
            {"type": "streaming", "url": {"resource": "https://open.spotify.com/artist/1"}},
            {"type": "other databases", "url": {"resource": "https://example.org/unknown"}},
            {"type": "wikidata", "url": {"resource": "https://www.wikidata.org/wiki/Q1"}}
          ]
        }
        """#)
        #expect(profile.kind == .group)
        #expect(profile.area == "Berlin")
        #expect(profile.begin == 2009)
        #expect(profile.end == 2015)
        #expect(profile.links.map(\.service) == [.website, .instagram, .spotify])
        #expect(profile.links[1].url.absoluteString == "https://www.instagram.com/band")
    }

    @Test("A solo artist without dates or links")
    func person() throws {
        let profile = try profile(#"{"type": "Person", "area": {"name": "Atlanta"}}"#)
        #expect(profile.kind == .person)
        #expect(profile.area == "Atlanta")
        #expect(profile.activeYears == nil)
        #expect(profile.links.isEmpty)
    }

    @Test("The picture comes from the Wikimedia Commons file MusicBrainz names")
    func portrait() throws {
        let profile = try profile(#"""
        {
          "type": "Person",
          "relations": [
            {"type": "image", "url": {"resource": "https://example.org/wiki/File:Wrong.jpg"}},
            {"type": "image", "url": {"resource": "https://commons.wikimedia.org/wiki/File:Some_Artist_(2019)%3F.jpg"}}
          ]
        }
        """#)
        #expect(
            profile.portraitURL?.absoluteString
                == "https://commons.wikimedia.org/wiki/Special:FilePath/Some_Artist_(2019)%3F.jpg?width=480"
        )
        #expect(profile.links.isEmpty)
        #expect(ArtistProfile.portrait(from: "https://commons.wikimedia.org/wiki/Category:Artists") == nil)
    }

    @Test("Services that play music are told apart from the rest")
    func listeningServices() {
        #expect(ArtistLink.Service.allCases.filter(\.playsMusic) == [.youtube, .spotify, .appleMusic, .bandcamp, .soundcloud])
    }
}
