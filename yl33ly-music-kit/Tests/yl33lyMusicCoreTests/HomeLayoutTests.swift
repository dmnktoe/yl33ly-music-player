import Testing
@testable import yl33lyMusicCore

@Suite("Home sections")
struct HomeLayoutTests {
    @Test("The standard order keeps Favorites and Mix of the Day apart")
    func featuredSectionsApart() throws {
        let sections = HomeLayout.standard.shown
        let favorites = try #require(sections.firstIndex(of: .favorites))
        let mix = try #require(sections.firstIndex(of: .dailyMix))
        let between = sections[(favorites + 1)..<mix].filter { $0 != .newReleases }
        #expect(!between.isEmpty)
        #expect(sections.count == HomeSection.allCases.count)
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
        let layout = try #require(HomeLayout(rawValue: "decades,!favorites,continueListening"))
        #expect(layout.entries.prefix(2).map(\.section) == [.decades, .favorites])
        #expect(layout.entries.count == HomeSection.allCases.count)
        #expect(layout.shown.contains(.randomSongs))
        #expect(!layout.shown.contains(.favorites))
        let favorites = try #require(layout.entries.firstIndex { $0.section == .favorites })
        #expect(layout.entries[favorites + 1].section == .recentlyPlayed)
    }

    @Test("Unknown names in a saved order are skipped")
    func unknownNames() throws {
        let layout = try #require(HomeLayout(rawValue: "nothing,decades"))
        #expect(layout.entries.count == HomeSection.allCases.count)
        #expect(layout.entries.contains { $0.section == .decades })
    }
}
