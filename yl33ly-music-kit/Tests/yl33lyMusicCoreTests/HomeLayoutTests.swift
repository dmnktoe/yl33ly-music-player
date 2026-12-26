import Testing
@testable import yl33lyMusicCore

@Suite("Home sections")
struct HomeLayoutTests {
    @Test("The standard order keeps Favorites and the featured mix apart")
    func featuredSectionsApart() throws {
        let sections = HomeLayout.standard.shown
        let favorites = try #require(sections.firstIndex(of: .favorites))
        let mix = try #require(sections.firstIndex(of: .featuredMix))
        let between = sections[(favorites + 1)..<mix].filter { $0 != .newReleases }
        #expect(!between.isEmpty)
        #expect(sections.count == HomeSection.allCases.count)
    }

    @Test("The standard order lists the playlists like the sidebar, below the featured mix")
    func playlistsLikeSidebar() throws {
        let sections = HomeLayout.standard.shown
        let mix = try #require(sections.firstIndex(of: .featuredMix))
        #expect(Array(sections[mix...].prefix(5)) == [.featuredMix, .smartPlaylists, .playlists, .madeForYou, .artists])
    }

    @Test("A saved order and its hidden sections survive the round trip")
    func roundTrip() throws {
        var layout = HomeLayout.standard
        layout.entries.swapAt(0, 3)
        layout.entries[1].isShown = false
        let restored = try #require(HomeLayout(rawValue: layout.rawValue))
        #expect(restored == layout)
        #expect(!restored.shown.contains(layout.entries[1].section))
    }

    @Test("A section the saved order does not know joins after its neighbor, shown")
    func newSection() throws {
        let layout = try #require(HomeLayout(rawValue: "artistSuggestions,!favorites,continueListening"))
        #expect(layout.entries.prefix(2).map(\.section) == [.artistSuggestions, .favorites])
        #expect(layout.entries.count == HomeSection.allCases.count)
        #expect(layout.shown.contains(.randomSongs))
        #expect(!layout.shown.contains(.favorites))
        let favorites = try #require(layout.entries.firstIndex { $0.section == .favorites })
        #expect(layout.entries[favorites + 1].section == .recentlyPlayed)
    }

    @Test("The featured mix takes the place and the visibility the Mix of the Day had")
    func featuredMixKeepsPlace() throws {
        let layout = try #require(HomeLayout(rawValue: "artists,!dailyMix,favorites"))
        let mix = try #require(layout.entries.first { $0.section == .featuredMix })
        #expect(!mix.isShown)
        #expect(layout.rawValue.contains("!dailyMix"))
    }

    @Test("Names a saved order still has from earlier versions are skipped")
    func unknownNames() throws {
        let layout = try #require(HomeLayout(rawValue: "nothing,decades,!artists"))
        #expect(layout.entries.count == HomeSection.allCases.count)
        #expect(!layout.shown.contains(.artists))
    }
}
